// -----------------------------------------------------------------------------
// kcu105_eth_transport.cpp
//
// High-speed Windows C++ Layer-2 Ethernet Tunnel transport & benchmark for the
// KCU105 PG047 SGMII Demo (EtherType 0x88B5, 18-byte tunnel header).
//
// Uses runtime dynamic loading of Npcap's Packet.dll (PacketOpenAdapter,
// PacketSendPackets bulk transmit via 16B dump_bpf_hdr, PacketReceivePacket
// via 20B bpf_hdr) with a concurrent RX thread enforcing XOFF/XON pacing.
// -----------------------------------------------------------------------------

#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <iphlpapi.h>

#include <atomic>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <random>
#include <string>
#include <thread>
#include <type_traits>
#include <vector>

// -----------------------------------------------------------------------------
// Minimal Npcap Packet.dll ABI definitions
// -----------------------------------------------------------------------------

// 20-byte header returned by PacketReceivePacket
#pragma pack(push, 1)
struct bpf_hdr {
    struct {
        long tv_sec;
        long tv_usec;
    } bh_tstamp;
    uint32_t bh_caplen;
    uint32_t bh_datalen;
    uint16_t bh_hdrlen;
    uint16_t _pad;
};
static_assert(sizeof(bpf_hdr) == 20, "Npcap RX bpf_hdr must be 20 bytes");

// 16-byte WinPcap/Npcap dump_bpf_hdr expected by PacketSendPackets
struct dump_bpf_hdr {
    struct {
        long tv_sec;
        long tv_usec;
    } ts;
    uint32_t caplen;
    uint32_t len;
};
static_assert(sizeof(dump_bpf_hdr) == 16, "Npcap TX dump_bpf_hdr must be 16 bytes");
#pragma pack(pop)

static inline size_t bpf_wordalign(size_t x) {
    return (x + 3u) & ~3u;
}

using fn_PacketGetAdapterNames     = int (*)(char*, unsigned long*);
using fn_PacketOpenAdapter         = void* (*)(const char*);
using fn_PacketCloseAdapter        = void (*)(void*);
using fn_PacketSetHwFilter         = int (*)(void*, uint32_t);
using fn_PacketSetBuff             = int (*)(void*, int);
using fn_PacketSetReadTimeout      = int (*)(void*, int);
using fn_PacketSetMinToCopy        = int (*)(void*, int);
using fn_PacketAllocatePacket      = void* (*)(void);
using fn_PacketFreePacket          = void (*)(void*);
using fn_PacketInitPacket          = void (*)(void*, void*, uint32_t);
using fn_PacketSendPackets         = uint32_t (*)(void*, void*, uint32_t, int);
using fn_PacketReceivePacket       = int (*)(void*, void*, int);
using fn_PacketSetLoopbackBehavior = int (*)(void*, int);

struct PacketApi {
    HMODULE dll = nullptr;
    fn_PacketGetAdapterNames     get_adapter_names     = nullptr;
    fn_PacketOpenAdapter         open_adapter          = nullptr;
    fn_PacketCloseAdapter        close_adapter         = nullptr;
    fn_PacketSetHwFilter         set_hw_filter         = nullptr;
    fn_PacketSetBuff             set_buff              = nullptr;
    fn_PacketSetReadTimeout      set_read_timeout      = nullptr;
    fn_PacketSetMinToCopy        set_min_to_copy       = nullptr;
    fn_PacketAllocatePacket      allocate_packet       = nullptr;
    fn_PacketFreePacket          free_packet           = nullptr;
    fn_PacketInitPacket          init_packet           = nullptr;
    fn_PacketSendPackets         send_packets          = nullptr;
    fn_PacketReceivePacket       receive_packet        = nullptr;
    fn_PacketSetLoopbackBehavior set_loopback_behavior = nullptr;

    bool load() {
        char sysdir[MAX_PATH] = {0};
        if (GetSystemDirectoryA(sysdir, MAX_PATH) > 0) {
            std::string npcap_dir = std::string(sysdir) + "\\Npcap";
            SetDllDirectoryA(npcap_dir.c_str());
        }
        dll = LoadLibraryA("Packet.dll");
        if (!dll) {
            std::cerr << "Error: Could not load Packet.dll. Ensure Npcap is installed.\n";
            return false;
        }
        auto sym = [&](auto& fn, const char* name) -> bool {
            void* raw = reinterpret_cast<void*>(GetProcAddress(dll, name));
            fn = reinterpret_cast<std::remove_reference_t<decltype(fn)>>(raw);
            if (!fn) {
                std::cerr << "Error: Missing Packet.dll symbol: " << name << "\n";
                return false;
            }
            return true;
        };
        bool ok = sym(get_adapter_names, "PacketGetAdapterNames") &&
                  sym(open_adapter,      "PacketOpenAdapter") &&
                  sym(close_adapter,     "PacketCloseAdapter") &&
                  sym(set_hw_filter,     "PacketSetHwFilter") &&
                  sym(set_buff,          "PacketSetBuff") &&
                  sym(set_read_timeout,  "PacketSetReadTimeout") &&
                  sym(set_min_to_copy,   "PacketSetMinToCopy") &&
                  sym(allocate_packet,   "PacketAllocatePacket") &&
                  sym(free_packet,       "PacketFreePacket") &&
                  sym(init_packet,       "PacketInitPacket") &&
                  sym(send_packets,      "PacketSendPackets") &&
                  sym(receive_packet,    "PacketReceivePacket");
        if (!ok) return false;
        set_loopback_behavior = reinterpret_cast<fn_PacketSetLoopbackBehavior>(
            reinterpret_cast<void*>(GetProcAddress(dll, "PacketSetLoopbackBehavior")));
        return true;
    }

    ~PacketApi() {
        if (dll) FreeLibrary(dll);
    }
};

static constexpr uint8_t  FPGA_MAC[6]    = {0x02, 0x00, 0x00, 0x00, 0x00, 0x01};
static constexpr uint8_t  HOST_MAC[6]    = {0x02, 0x00, 0x00, 0x00, 0x00, 0x02};
static constexpr uint16_t TUNNEL_ETYPE   = 0x88B5;
static constexpr size_t   TUNNEL_HDR_LEN = 18;
static constexpr size_t   MAX_FRAG_BYTES = 1496;

struct AdapterInfo {
    std::string npf_name;
    std::string friendly_name;
    std::string description;
};

static std::vector<AdapterInfo> enumerate_adapters(PacketApi& api) {
    std::vector<AdapterInfo> result;

    // 1. Query IP Helper API for FriendlyName + Description keyed by GUID
    ULONG buf_len = 64 * 1024;
    std::vector<uint8_t> ip_buf(buf_len);
    auto* addrs = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(ip_buf.data());
    if (GetAdaptersAddresses(AF_UNSPEC, GAA_FLAG_INCLUDE_ALL_INTERFACES, nullptr, addrs, &buf_len) != NO_ERROR) {
        ip_buf.resize(buf_len);
        addrs = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(ip_buf.data());
        if (GetAdaptersAddresses(AF_UNSPEC, GAA_FLAG_INCLUDE_ALL_INTERFACES, nullptr, addrs, &buf_len) != NO_ERROR) {
            addrs = nullptr;
        }
    }

    // 2. Query Packet.dll for active \Device\NPF_{GUID} names (double-null-terminated ASCII)
    unsigned long names_len = 32 * 1024;
    std::vector<char> names_buf(names_len, 0);
    if (!api.get_adapter_names(names_buf.data(), &names_len)) {
        names_buf.resize(names_len, 0);
        if (!api.get_adapter_names(names_buf.data(), &names_len)) {
            return result;
        }
    }

    const char* p = names_buf.data();
    while (*p != '\0') {
        std::string npf(p);
        p += npf.size() + 1;

        AdapterInfo info;
        info.npf_name = npf;
        for (auto* a = addrs; a != nullptr; a = a->Next) {
            if (a->AdapterName && npf.find(a->AdapterName) != std::string::npos) {
                if (a->FriendlyName) {
                    int n = WideCharToMultiByte(CP_UTF8, 0, a->FriendlyName, -1, nullptr, 0, nullptr, nullptr);
                    if (n > 1) {
                        info.friendly_name.resize(n - 1);
                        WideCharToMultiByte(CP_UTF8, 0, a->FriendlyName, -1, &info.friendly_name[0], n, nullptr, nullptr);
                    }
                }
                if (a->Description) {
                    int n = WideCharToMultiByte(CP_UTF8, 0, a->Description, -1, nullptr, 0, nullptr, nullptr);
                    if (n > 1) {
                        info.description.resize(n - 1);
                        WideCharToMultiByte(CP_UTF8, 0, a->Description, -1, &info.description[0], n, nullptr, nullptr);
                    }
                }
                break;
            }
        }
        result.push_back(std::move(info));
    }
    return result;
}

// Minimal _PACKET layout matching Packet.dll's PacketInitPacket / PacketReceivePacket
struct NpcapPacketObj {
    HANDLE     hEvent;
    OVERLAPPED OverLapped;
    void*      Buffer;
    uint32_t   Length;
    uint32_t   ulBytesReceived;
    int        bIoComplete;
};

static std::vector<uint8_t> build_frame(
    uint8_t seq_num,
    uint32_t frame_id,
    const uint8_t* payload,
    uint16_t plen,
    bool is_sop,
    bool is_eop
) {
    uint16_t pad_len = (plen < 42) ? static_cast<uint16_t>(42 - plen) : 0;
    std::vector<uint8_t> pkt(TUNNEL_HDR_LEN + plen + pad_len, 0);

    std::memcpy(&pkt[0], FPGA_MAC, 6);
    std::memcpy(&pkt[6], HOST_MAC, 6);
    pkt[12] = static_cast<uint8_t>((TUNNEL_ETYPE >> 8) & 0xFF);
    pkt[13] = static_cast<uint8_t>(TUNNEL_ETYPE & 0xFF);
    pkt[14] = static_cast<uint8_t>((is_sop ? 0x02 : 0x00) | (is_eop ? 0x01 : 0x00));
    pkt[15] = seq_num;
    pkt[16] = static_cast<uint8_t>((plen >> 8) & 0xFF);
    pkt[17] = static_cast<uint8_t>(plen & 0xFF);

    if (plen > 0 && payload != nullptr) {
        std::memcpy(&pkt[TUNNEL_HDR_LEN], payload, plen);
    }
    if (plen >= 4) {
        pkt[18] = static_cast<uint8_t>((frame_id >> 24) & 0xFF);
        pkt[19] = static_cast<uint8_t>((frame_id >> 16) & 0xFF);
        pkt[20] = static_cast<uint8_t>((frame_id >> 8) & 0xFF);
        pkt[21] = static_cast<uint8_t>(frame_id & 0xFF);
    }
    return pkt;
}

int main(int argc, char** argv) {
    std::string iface_arg;
    bool list_ifaces    = false;
    uint64_t num_frames = 0;
    double target_mb    = 0.0;
    uint16_t payload_sz = 1400;
    uint32_t batch_pkts = 64;
    uint32_t pace_us    = 0;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--list-ifaces") {
            list_ifaces = true;
        } else if ((a == "-i" || a == "--iface") && i + 1 < argc) {
            iface_arg = argv[++i];
        } else if ((a == "-c" || a == "--frames") && i + 1 < argc) {
            num_frames = std::strtoull(argv[++i], nullptr, 10);
        } else if (a == "--mb" && i + 1 < argc) {
            target_mb = std::atof(argv[++i]);
        } else if (a == "--payload" && i + 1 < argc) {
            payload_sz = static_cast<uint16_t>(std::atoi(argv[++i]));
        } else if (a == "--batch" && i + 1 < argc) {
            batch_pkts = static_cast<uint32_t>(std::atoi(argv[++i]));
        } else if (a == "--pace-us" && i + 1 < argc) {
            pace_us = static_cast<uint32_t>(std::atoi(argv[++i]));
        } else {
            std::cerr << "Usage: " << argv[0]
                      << " [--list-ifaces] --iface <name> [--frames N | --mb M] [--payload 46..1496] [--batch 64] [--pace-us 0]\n";
            return 1;
        }
    }

    if (payload_sz < 46 || payload_sz > MAX_FRAG_BYTES) {
        std::cerr << "Error: --payload must be between 46 and " << MAX_FRAG_BYTES << " bytes.\n";
        return 1;
    }

    PacketApi api;
    if (!api.load()) return 1;

    auto adapters = enumerate_adapters(api);
    if (list_ifaces) {
        for (size_t i = 0; i < adapters.size(); ++i) {
            std::cout << "[" << i << "] \"" << adapters[i].friendly_name << "\"  "
                      << adapters[i].npf_name << "  (" << adapters[i].description << ")\n";
        }
        return 0;
    }

    if (iface_arg.empty()) {
        std::cerr << "Error: --iface is required (use --list-ifaces to inspect adapters).\n";
        return 1;
    }

    if (target_mb > 0.0) {
        num_frames = static_cast<uint64_t>((target_mb * 1e6) / payload_sz);
    } else if (num_frames == 0) {
        num_frames = 10000;
    }

    const AdapterInfo* chosen = nullptr;
    for (const auto& ad : adapters) {
        if (ad.friendly_name == iface_arg || ad.npf_name == iface_arg) {
            chosen = &ad;
            break;
        }
    }
    if (!chosen) {
        for (const auto& ad : adapters) {
            if (ad.description.find(iface_arg) != std::string::npos ||
                ad.npf_name.find(iface_arg) != std::string::npos) {
                chosen = &ad;
                break;
            }
        }
    }
    if (!chosen) {
        std::cerr << "Error: Could not find interface matching '" << iface_arg << "'\n";
        return 1;
    }

    void* rx_adapter = api.open_adapter(chosen->npf_name.c_str());
    void* tx_adapter = api.open_adapter(chosen->npf_name.c_str());
    if (!rx_adapter || !tx_adapter) {
        std::cerr << "Error: PacketOpenAdapter failed on " << chosen->npf_name << "\n";
        return 1;
    }

    api.set_hw_filter(rx_adapter, NDIS_PACKET_TYPE_PROMISCUOUS);
    if (api.set_loopback_behavior) {
        api.set_loopback_behavior(rx_adapter, 2); // 2 = NPF_DISABLE_LOOPBACK
    }
    if (!api.set_buff(rx_adapter, 16 * 1024 * 1024)) {
        api.set_buff(rx_adapter, 4 * 1024 * 1024);
    }
    api.set_read_timeout(rx_adapter, 1);
    api.set_min_to_copy(rx_adapter, 32768);

    std::vector<uint8_t> proto_payload(payload_sz);
    std::mt19937 rng(0x12345678);
    for (auto& b : proto_payload) b = static_cast<uint8_t>(rng() & 0xFF);

    std::atomic<bool>     rx_stop{false};
    std::atomic<bool>     tx_paused{false};
    std::atomic<uint64_t> rx_data_frames{0};
    std::atomic<uint64_t> rx_xoff_cnt{0};
    std::atomic<uint64_t> rx_xon_cnt{0};
    std::atomic<uint64_t> rx_bad_len{0};

    // Background RX thread draining PacketReceivePacket bulk buffers (20B bpf_hdr)
    std::thread rx_thread([&]() {
        SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_TIME_CRITICAL);
        std::vector<uint8_t> rx_buf(4 * 1024 * 1024);
        void* rx_pkt = api.allocate_packet();
        api.init_packet(rx_pkt, rx_buf.data(), static_cast<uint32_t>(rx_buf.size()));

        while (!rx_stop.load(std::memory_order_relaxed)) {
            if (!api.receive_packet(rx_adapter, rx_pkt, 1)) continue;
            auto* pobj = reinterpret_cast<NpcapPacketObj*>(rx_pkt);
            uint32_t bytes_rcvd = pobj->ulBytesReceived;
            size_t off = 0;

            while (off + sizeof(bpf_hdr) <= bytes_rcvd) {
                const auto* bh = reinterpret_cast<const bpf_hdr*>(rx_buf.data() + off);
                if (bh->bh_hdrlen < sizeof(bpf_hdr) || off + bh->bh_hdrlen + bh->bh_caplen > bytes_rcvd) {
                    break;
                }
                const uint8_t* pkt = rx_buf.data() + off + bh->bh_hdrlen;
                uint32_t caplen = bh->bh_caplen;
                off += bpf_wordalign(static_cast<size_t>(bh->bh_hdrlen) + caplen);

                if (caplen < TUNNEL_HDR_LEN) continue;
                if (pkt[12] != 0x88 || pkt[13] != 0xB5) continue;
                if (std::memcmp(&pkt[6], FPGA_MAC, 6) != 0) continue;

                uint8_t flags = pkt[14];
                if ((flags & 0x04) != 0) {
                    uint8_t ctrl_op = (flags >> 3) & 0x03;
                    if (ctrl_op == 0x01) {
                        tx_paused.store(true, std::memory_order_release);
                        rx_xoff_cnt.fetch_add(1, std::memory_order_relaxed);
                    } else if (ctrl_op == 0x02) {
                        tx_paused.store(false, std::memory_order_release);
                        rx_xon_cnt.fetch_add(1, std::memory_order_relaxed);
                    }
                } else {
                    uint16_t plen = (static_cast<uint16_t>(pkt[16]) << 8) | pkt[17];
                    if (plen != payload_sz || caplen < TUNNEL_HDR_LEN + plen) {
                        rx_bad_len.fetch_add(1, std::memory_order_relaxed);
                    }
                    rx_data_frames.fetch_add(1, std::memory_order_relaxed);
                }
            }
        }
        api.free_packet(rx_pkt);
    });

    // Give rx_thread 150 ms to arm promiscuous NDIS filter before blasting TX
    std::this_thread::sleep_for(std::chrono::milliseconds(150));

    // Pre-build a bulk PacketSendPackets buffer (16B dump_bpf_hdr + raw frame, unpadded)
    auto sample_frame = build_frame(0, 0, proto_payload.data(), payload_sz, true, true);
    const size_t entry_stride = sizeof(dump_bpf_hdr) + sample_frame.size();
    std::vector<uint8_t> bulk_tx_buf(batch_pkts * entry_stride, 0);

    const size_t wire_frame_bytes = TUNNEL_HDR_LEN + payload_sz + 4;
    std::cout << "Streaming " << num_frames << " frames ("
              << (num_frames * payload_sz) / 1e6 << " MB payload, "
              << (num_frames * wire_frame_bytes) / 1e6 << " MB wire) on \""
              << chosen->friendly_name << "\" (" << chosen->description << ", batch=" << batch_pkts << ")...\n";

    auto t_start = std::chrono::steady_clock::now();
    uint64_t sent = 0;

    while (sent < num_frames) {
        while (tx_paused.load(std::memory_order_acquire)) {
            std::this_thread::yield();
        }

        uint32_t count_in_batch = 0;
        while (count_in_batch < batch_pkts && sent < num_frames) {
            auto frame = build_frame(
                static_cast<uint8_t>(sent & 0xFF),
                static_cast<uint32_t>(sent),
                proto_payload.data(),
                payload_sz,
                true,
                true
            );
            uint8_t* dst = bulk_tx_buf.data() + count_in_batch * entry_stride;
            auto* dh = reinterpret_cast<dump_bpf_hdr*>(dst);
            dh->ts.tv_sec  = 0;
            dh->ts.tv_usec = 0;
            dh->caplen     = static_cast<uint32_t>(frame.size());
            dh->len        = static_cast<uint32_t>(frame.size());
            std::memcpy(dst + sizeof(dump_bpf_hdr), frame.data(), frame.size());
            ++sent;
            ++count_in_batch;
        }

        uint32_t batch_bytes = static_cast<uint32_t>(count_in_batch * entry_stride);
        uint32_t tx_rc = api.send_packets(tx_adapter, bulk_tx_buf.data(), batch_bytes, 1);
        if (tx_rc == 0) {
            std::cerr << "PacketSendPackets failed at frame " << sent << "\n";
            break;
        }
        if (pace_us > 0) {
            auto pace_until = std::chrono::steady_clock::now() + std::chrono::microseconds(pace_us);
            while (std::chrono::steady_clock::now() < pace_until) {
                YieldProcessor();
            }
        } else {
            std::this_thread::yield();
        }
    }

    auto t_tx_done = std::chrono::steady_clock::now();

    auto drain_deadline = std::chrono::steady_clock::now() + std::chrono::milliseconds(1500);
    while (rx_data_frames.load(std::memory_order_relaxed) < sent &&
           std::chrono::steady_clock::now() < drain_deadline) {
        std::this_thread::sleep_for(std::chrono::milliseconds(5));
    }

    auto t_end = std::chrono::steady_clock::now();
    rx_stop.store(true, std::memory_order_relaxed);
    rx_thread.join();

    api.close_adapter(tx_adapter);
    api.close_adapter(rx_adapter);

    double tx_sec  = std::chrono::duration<double>(t_tx_done - t_start).count();
    double tot_sec = std::chrono::duration<double>(t_end - t_start).count();
    uint64_t rcvd  = rx_data_frames.load();
    double tx_mbps = (sent * wire_frame_bytes * 8.0) / (tx_sec * 1e6);
    double rx_mbps = (rcvd * wire_frame_bytes * 8.0) / (tot_sec * 1e6);

    std::cout << "Summary: Sent=" << sent
              << ", Received=" << rcvd
              << ", Missing=" << (sent >= rcvd ? sent - rcvd : 0)
              << ", BadLen=" << rx_bad_len.load()
              << ", XOFF=" << rx_xoff_cnt.load()
              << ", XON=" << rx_xon_cnt.load() << "\n";
    std::cout << "Throughput: TX=" << tx_mbps << " Mbps (" << (sent / tx_sec) << " pps)"
              << " | Loopback=" << rx_mbps << " Mbps (Total=" << (tot_sec * 1000.0) << " ms)\n";

    return (rcvd == sent && rx_bad_len.load() == 0) ? 0 : 1;
}
