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
#include <fstream>
#include <iomanip>
#include <iostream>
#include <mutex>
#include <string>
#include <thread>
#include <type_traits>
#include <unordered_map>
#include <vector>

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

struct NpcapPacketObj {
    HANDLE     hEvent;
    OVERLAPPED OverLapped;
    void*      Buffer;
    uint32_t   Length;
    uint32_t   ulBytesReceived;
    int        bIoComplete;
};

struct AdapterInfo {
    std::string npf_name;
    std::string friendly_name;
    std::string description;
};

static std::vector<AdapterInfo> enumerate_adapters(PacketApi& api) {
    std::vector<AdapterInfo> result;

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

// -----------------------------------------------------------------------------
// Tunnel Protocol Constants & Pattern Generators
// -----------------------------------------------------------------------------

static constexpr uint8_t  FPGA_MAC[6]       = {0x02, 0x00, 0x00, 0x00, 0x00, 0x01};
static constexpr uint8_t  HOST_MAC[6]       = {0x02, 0x00, 0x00, 0x00, 0x00, 0x02};
static constexpr uint16_t TUNNEL_ETYPE      = 0x88B5;
static constexpr size_t   ETH_TUNNEL_HDR    = 18;
static constexpr size_t   BUS_TUNNEL_HDR    = 16;
static constexpr size_t   MAX_PAYLOAD_BYTES = 1472;
static constexpr uint64_t DDR4_SIZE_BYTES   = 0x80000000ULL; // 2 GB

enum TunnelOpcode : uint8_t {
    TUNNEL_OP_NOP         = 0x00,
    TUNNEL_OP_WRITE_REQ   = 0x01,
    TUNNEL_OP_READ_REQ    = 0x02,
    TUNNEL_OP_STATUS_REQ  = 0x03,
    TUNNEL_OP_WRITE_RESP  = 0x81,
    TUNNEL_OP_READ_RESP   = 0x82,
    TUNNEL_OP_STATUS_RESP = 0x83
};

enum TunnelStatus : uint8_t {
    TUNNEL_STS_OK          = 0x00,
    TUNNEL_STS_ACCESS_ERR  = 0x01,
    TUNNEL_STS_UNSUPPORTED = 0x02,
    TUNNEL_STS_MALFORMED   = 0x03
};

enum class PatternMode {
    NONE,
    INC,
    PRBS,
    FILE_DATA
};

static std::vector<uint8_t> generate_pattern_bytes(PatternMode mode, size_t len, uint32_t seed) {
    std::vector<uint8_t> buf(len, 0);
    if (mode == PatternMode::INC) {
        for (size_t i = 0; i < len; ++i) {
            buf[i] = static_cast<uint8_t>((seed + i) & 0xFFu);
        }
    } else if (mode == PatternMode::PRBS) {
        uint32_t lfsr = (seed != 0) ? seed : 0xACE1u;
        for (size_t i = 0; i < len; ++i) {
            for (int bit = 0; bit < 8; ++bit) {
                uint32_t lsb = lfsr & 1u;
                lfsr >>= 1;
                if (lsb) lfsr ^= 0xD0000001u;
            }
            buf[i] = static_cast<uint8_t>(lfsr & 0xFFu);
        }
    }
    return buf;
}

static std::vector<uint8_t> build_tunnel_eth_frame(
    uint8_t seq_num,
    uint8_t opcode,
    uint8_t tag,
    uint8_t attr,
    uint16_t byte_len,
    uint64_t addr,
    const uint8_t* payload,
    size_t payload_sz
) {
    uint16_t tunnel_plen = static_cast<uint16_t>(BUS_TUNNEL_HDR + payload_sz);
    uint16_t pad_len     = (tunnel_plen < 42) ? static_cast<uint16_t>(42 - tunnel_plen) : 0;
    std::vector<uint8_t> pkt(ETH_TUNNEL_HDR + tunnel_plen + pad_len, 0);

    std::memcpy(&pkt[0], FPGA_MAC, 6);
    std::memcpy(&pkt[6], HOST_MAC, 6);
    pkt[12] = static_cast<uint8_t>((TUNNEL_ETYPE >> 8) & 0xFF);
    pkt[13] = static_cast<uint8_t>(TUNNEL_ETYPE & 0xFF);
    pkt[14] = 0x03; // SOP=1, EOP=1
    pkt[15] = seq_num;
    pkt[16] = static_cast<uint8_t>((tunnel_plen >> 8) & 0xFF);
    pkt[17] = static_cast<uint8_t>(tunnel_plen & 0xFF);

    pkt[18] = opcode;
    pkt[19] = tag;
    pkt[20] = attr;
    pkt[21] = 0x00;
    pkt[22] = static_cast<uint8_t>(byte_len & 0xFF);
    pkt[23] = static_cast<uint8_t>((byte_len >> 8) & 0xFF);
    pkt[24] = 0x00;
    pkt[25] = 0x00;
    for (int i = 0; i < 8; ++i) {
        pkt[26 + i] = static_cast<uint8_t>((addr >> (i * 8)) & 0xFF);
    }

    if (payload_sz > 0 && payload != nullptr) {
        std::memcpy(&pkt[ETH_TUNNEL_HDR + BUS_TUNNEL_HDR], payload, payload_sz);
    }
    return pkt;
}

struct TunnelResponse {
    uint8_t              opcode = 0;
    uint8_t              tag    = 0;
    uint8_t              status = 0xFF;
    uint16_t             byte_len = 0;
    uint64_t             addr   = 0;
    std::vector<uint8_t> payload;
};

struct TunnelSession {
    PacketApi& api;
    void*      rx_adapter = nullptr;
    void*      tx_adapter = nullptr;

    std::atomic<bool>     rx_stop{false};
    std::atomic<bool>     tx_paused{false};
    std::atomic<uint64_t> xoff_cnt{0};
    std::atomic<uint64_t> xon_cnt{0};

    std::mutex                                  mtx;
    std::unordered_map<uint8_t, TunnelResponse> rx_map;
    std::thread                                 rx_thread;

    uint8_t next_seq = 0;
    uint8_t next_tag = 1;

    TunnelSession(PacketApi& a, void* rx, void* tx) : api(a), rx_adapter(rx), tx_adapter(tx) {
        rx_thread = std::thread([this]() { rx_loop(); });
        std::this_thread::sleep_for(std::chrono::milliseconds(150));
    }

    ~TunnelSession() {
        rx_stop.store(true, std::memory_order_relaxed);
        if (rx_thread.joinable()) rx_thread.join();
    }

    void rx_loop() {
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

                if (caplen < ETH_TUNNEL_HDR) continue;
                if (pkt[12] != 0x88 || pkt[13] != 0xB5) continue;
                if (std::memcmp(&pkt[6], FPGA_MAC, 6) != 0) continue;

                uint8_t flags = pkt[14];
                if ((flags & 0x04) != 0) {
                    uint8_t ctrl_op = (flags >> 3) & 0x03;
                    if (ctrl_op == 0x01) {
                        tx_paused.store(true, std::memory_order_release);
                        xoff_cnt.fetch_add(1, std::memory_order_relaxed);
                    } else if (ctrl_op == 0x02) {
                        tx_paused.store(false, std::memory_order_release);
                        xon_cnt.fetch_add(1, std::memory_order_relaxed);
                    }
                    continue;
                }

                uint16_t plen = (static_cast<uint16_t>(pkt[16]) << 8) | pkt[17];
                if (plen < BUS_TUNNEL_HDR || caplen < ETH_TUNNEL_HDR + plen) continue;

                TunnelResponse rsp;
                rsp.opcode   = pkt[18];
                rsp.tag      = pkt[19];
                rsp.status   = pkt[21];
                rsp.byte_len = static_cast<uint16_t>(pkt[22]) | (static_cast<uint16_t>(pkt[23]) << 8);
                rsp.addr     = 0;
                for (int i = 0; i < 8; ++i) {
                    rsp.addr |= (static_cast<uint64_t>(pkt[26 + i]) << (i * 8));
                }
                size_t data_bytes = (rsp.opcode == TUNNEL_OP_READ_RESP && rsp.status == TUNNEL_STS_OK)
                                        ? rsp.byte_len
                                        : 0;
                if (ETH_TUNNEL_HDR + BUS_TUNNEL_HDR + data_bytes <= caplen) {
                    rsp.payload.assign(
                        pkt + ETH_TUNNEL_HDR + BUS_TUNNEL_HDR,
                        pkt + ETH_TUNNEL_HDR + BUS_TUNNEL_HDR + data_bytes
                    );
                }

                std::lock_guard<std::mutex> lk(mtx);
                rx_map[rsp.tag] = std::move(rsp);
            }
        }
        api.free_packet(rx_pkt);
    }

    bool transact(
        uint8_t opcode,
        uint64_t addr,
        uint16_t byte_len,
        const uint8_t* wr_data,
        size_t wr_len,
        TunnelResponse& out_rsp,
        int timeout_ms = 2000
    ) {
        while (tx_paused.load(std::memory_order_acquire)) {
            std::this_thread::yield();
        }

        uint8_t tag = next_tag++;
        if (next_tag == 0) next_tag = 1;

        {
            std::lock_guard<std::mutex> lk(mtx);
            rx_map.erase(tag);
        }

        auto frame = build_tunnel_eth_frame(
            next_seq++, opcode, tag, 0x00, byte_len, addr, wr_data, wr_len
        );

        std::vector<uint8_t> tx_buf(sizeof(dump_bpf_hdr) + frame.size(), 0);
        auto* dh = reinterpret_cast<dump_bpf_hdr*>(tx_buf.data());
        dh->caplen = static_cast<uint32_t>(frame.size());
        dh->len    = static_cast<uint32_t>(frame.size());
        std::memcpy(tx_buf.data() + sizeof(dump_bpf_hdr), frame.data(), frame.size());

        if (api.send_packets(tx_adapter, tx_buf.data(), static_cast<uint32_t>(tx_buf.size()), 1) == 0) {
            std::cerr << "Error: PacketSendPackets failed.\n";
            return false;
        }

        auto deadline = std::chrono::steady_clock::now() + std::chrono::milliseconds(timeout_ms);
        while (std::chrono::steady_clock::now() < deadline) {
            {
                std::lock_guard<std::mutex> lk(mtx);
                auto it = rx_map.find(tag);
                if (it != rx_map.end()) {
                    out_rsp = std::move(it->second);
                    rx_map.erase(it);
                    return true;
                }
            }
            YieldProcessor();
        }

        std::cerr << "Error: Timeout waiting for tunnel response (opcode=0x"
                  << std::hex << static_cast<int>(opcode)
                  << ", tag=0x" << static_cast<int>(tag)
                  << ", addr=0x" << addr << std::dec << ")\n";
        return false;
    }
};

// -----------------------------------------------------------------------------
// CLI Helpers & Entry Point
// -----------------------------------------------------------------------------

static void print_usage(const char* prog) {
    std::cerr
        << "Usage:\n"
        << "  " << prog << " --list-ifaces\n"
        << "  " << prog << " --iface <name> --status\n"
        << "  " << prog << " --iface <name> --write --addr <offset> [--len <bytes> --pattern <inc|prbs> [--seed <val>] | --file <in.bin>]\n"
        << "  " << prog << " --iface <name> --read  --addr <offset> [--len <bytes> [--pattern <inc|prbs> [--seed <val>]]] [--file <exp.bin>] [--out <dump.bin>]\n\n"
        << "Options:\n"
        << "  --list-ifaces          List Npcap Ethernet interfaces\n"
        << "  -i, --iface <name>     Interface friendly name, description substring, or NPF device\n"
        << "  --status               Send tunnel STATUS_REQ (0x03) to verify link & bridge\n"
        << "  --write                Write data to KCU105 DDR4 (0x00000000..0x7FFFFFFF)\n"
        << "  --read                 Read data from KCU105 DDR4 (and optionally verify/dump)\n"
        << "  --addr <offset>        DDR4 byte offset (decimal or 0x-prefixed hex, default 0)\n"
        << "  --len <bytes>          Byte length for pattern write/read (decimal or 0x-prefixed hex)\n"
        << "  --pattern <inc|prbs>   Deterministic data generator ('inc' or 32-bit LFSR 'prbs')\n"
        << "  --seed <val>           Seed/start value for --pattern (default 0x0000ACE1)\n"
        << "  --file <path>          Input binary file for --write, or expected binary file for --read\n"
        << "  --out <path>           Output binary file path to save data read from DDR4\n";
}

static bool load_binary_file(const std::string& path, std::vector<uint8_t>& out) {
    std::ifstream ifs(path, std::ios::binary | std::ios::ate);
    if (!ifs) {
        std::cerr << "Error: Cannot open input file '" << path << "'\n";
        return false;
    }
    std::streamsize sz = ifs.tellg();
    if (sz <= 0) {
        std::cerr << "Error: File '" << path << "' is empty or unreadable.\n";
        return false;
    }
    ifs.seekg(0, std::ios::beg);
    out.resize(static_cast<size_t>(sz));
    if (!ifs.read(reinterpret_cast<char*>(out.data()), sz)) {
        std::cerr << "Error: Failed reading '" << path << "'\n";
        return false;
    }
    return true;
}

static bool save_binary_file(const std::string& path, const std::vector<uint8_t>& data) {
    std::ofstream ofs(path, std::ios::binary);
    if (!ofs) {
        std::cerr << "Error: Cannot open output file '" << path << "'\n";
        return false;
    }
    if (!data.empty()) {
        ofs.write(reinterpret_cast<const char*>(data.data()), static_cast<std::streamsize>(data.size()));
    }
    return static_cast<bool>(ofs);
}

int main(int argc, char** argv) {
    std::string iface_arg;
    bool list_ifaces = false;
    bool do_status   = false;
    bool do_write    = false;
    bool do_read     = false;

    uint64_t    addr        = 0;
    uint64_t    len         = 0;
    bool        has_len     = false;
    PatternMode pat_mode    = PatternMode::NONE;
    uint32_t    seed        = 0x0000ACE1u;
    std::string in_file;
    std::string out_file;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--list-ifaces") {
            list_ifaces = true;
        } else if ((a == "-i" || a == "--iface") && i + 1 < argc) {
            iface_arg = argv[++i];
        } else if (a == "--status") {
            do_status = true;
        } else if (a == "--write") {
            do_write = true;
        } else if (a == "--read") {
            do_read = true;
        } else if (a == "--addr" && i + 1 < argc) {
            addr = std::strtoull(argv[++i], nullptr, 0);
        } else if (a == "--len" && i + 1 < argc) {
            len = std::strtoull(argv[++i], nullptr, 0);
            has_len = true;
        } else if (a == "--pattern" && i + 1 < argc) {
            std::string p = argv[++i];
            if (p == "inc") pat_mode = PatternMode::INC;
            else if (p == "prbs") pat_mode = PatternMode::PRBS;
            else {
                std::cerr << "Error: Unknown pattern '" << p << "' (use 'inc' or 'prbs').\n";
                return 1;
            }
        } else if (a == "--seed" && i + 1 < argc) {
            seed = static_cast<uint32_t>(std::strtoul(argv[++i], nullptr, 0));
        } else if (a == "--file" && i + 1 < argc) {
            in_file = argv[++i];
        } else if (a == "--out" && i + 1 < argc) {
            out_file = argv[++i];
        } else {
            print_usage(argv[0]);
            return 1;
        }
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

    if (iface_arg.empty() || (!do_status && !do_write && !do_read)) {
        print_usage(argv[0]);
        return 1;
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
        api.set_loopback_behavior(rx_adapter, 2);
    }
    if (!api.set_buff(rx_adapter, 16 * 1024 * 1024)) {
        api.set_buff(rx_adapter, 4 * 1024 * 1024);
    }
    api.set_read_timeout(rx_adapter, 1);
    api.set_min_to_copy(rx_adapter, 64);
    int exit_code = 0;
    {
        TunnelSession session(api, rx_adapter, tx_adapter);

        if (do_status) {
            TunnelResponse rsp;
            if (!session.transact(TUNNEL_OP_STATUS_REQ, addr, 0, nullptr, 0, rsp)) {
                exit_code = 1;
            } else if (rsp.opcode != TUNNEL_OP_STATUS_RESP || rsp.status != TUNNEL_STS_OK) {
                std::cerr << "Status check failed: opcode=0x" << std::hex << static_cast<int>(rsp.opcode)
                          << ", status=0x" << static_cast<int>(rsp.status) << std::dec << "\n";
                exit_code = 1;
            } else {
                std::cout << "Tunnel STATUS_REQ OK on \"" << chosen->friendly_name
                          << "\" (echo addr=0x" << std::hex << rsp.addr << std::dec << ")\n";
            }
        }

        std::vector<uint8_t> ref_buf;
        if (exit_code == 0 && (!in_file.empty())) {
            if (!load_binary_file(in_file, ref_buf)) {
                exit_code = 1;
            } else {
                if (!has_len) {
                    len = ref_buf.size();
                    has_len = true;
                } else if (len > ref_buf.size()) {
                    std::cerr << "Error: --len (" << len << ") exceeds file size (" << ref_buf.size() << ")\n";
                    exit_code = 1;
                } else {
                    ref_buf.resize(static_cast<size_t>(len));
                }
                pat_mode = PatternMode::FILE_DATA;
            }
        } else if (exit_code == 0 && (do_write || (do_read && pat_mode != PatternMode::NONE))) {
            if (!has_len || len == 0) {
                std::cerr << "Error: --len <bytes> is required when using --pattern.\n";
                exit_code = 1;
            } else {
                if (pat_mode == PatternMode::NONE) pat_mode = PatternMode::INC;
                ref_buf = generate_pattern_bytes(pat_mode, static_cast<size_t>(len), seed);
            }
        }

        if (exit_code == 0 && (do_write || do_read)) {
            if (!has_len || len == 0) {
                std::cerr << "Error: Specify --len <bytes> or --file <path>.\n";
                exit_code = 1;
            } else if (addr + len > DDR4_SIZE_BYTES) {
                std::cerr << "Error: Range [0x" << std::hex << addr << " .. 0x" << (addr + len)
                          << ") exceeds 2 GB DDR4 window (0x80000000).\n" << std::dec;
                exit_code = 1;
            }
        }

        if (exit_code == 0 && do_write) {
            std::cout << "Writing " << len << " bytes to DDR4 @ 0x" << std::hex << addr << std::dec << "...\n";
            auto t0 = std::chrono::steady_clock::now();
            uint64_t offset = 0;
            uint64_t frames = 0;
            while (offset < len) {
                uint16_t chunk = static_cast<uint16_t>(
                    std::min<uint64_t>(MAX_PAYLOAD_BYTES, len - offset)
                );
                TunnelResponse rsp;
                if (!session.transact(
                        TUNNEL_OP_WRITE_REQ,
                        addr + offset,
                        chunk,
                        ref_buf.data() + offset,
                        chunk,
                        rsp)) {
                    exit_code = 1;
                    break;
                }
                if (rsp.opcode != TUNNEL_OP_WRITE_RESP || rsp.status != TUNNEL_STS_OK) {
                    std::cerr << "Write error @ 0x" << std::hex << (addr + offset)
                              << ": opcode=0x" << static_cast<int>(rsp.opcode)
                              << ", status=0x" << static_cast<int>(rsp.status) << std::dec << "\n";
                    exit_code = 1;
                    break;
                }
                offset += chunk;
                ++frames;
            }
            auto t1 = std::chrono::steady_clock::now();
            if (exit_code == 0) {
                double sec  = std::chrono::duration<double>(t1 - t0).count();
                double mbps = (static_cast<double>(len) * 8.0) / (sec * 1e6);
                std::cout << "Write complete: " << len << " bytes in " << frames << " frames ("
                          << std::fixed << std::setprecision(2) << (sec * 1000.0) << " ms, "
                          << mbps << " Mbps, XOFF=" << session.xoff_cnt.load() << ")\n";
            }
        }

        if (exit_code == 0 && do_read) {
            std::cout << "Reading " << len << " bytes from DDR4 @ 0x" << std::hex << addr << std::dec << "...\n";
            std::vector<uint8_t> rd_buf(static_cast<size_t>(len), 0);
            auto t0 = std::chrono::steady_clock::now();
            uint64_t offset = 0;
            uint64_t frames = 0;
            while (offset < len) {
                uint16_t chunk = static_cast<uint16_t>(
                    std::min<uint64_t>(MAX_PAYLOAD_BYTES, len - offset)
                );
                TunnelResponse rsp;
                if (!session.transact(
                        TUNNEL_OP_READ_REQ,
                        addr + offset,
                        chunk,
                        nullptr,
                        0,
                        rsp)) {
                    exit_code = 1;
                    break;
                }
                if (rsp.opcode != TUNNEL_OP_READ_RESP || rsp.status != TUNNEL_STS_OK) {
                    std::cerr << "Read error @ 0x" << std::hex << (addr + offset)
                              << ": opcode=0x" << static_cast<int>(rsp.opcode)
                              << ", status=0x" << static_cast<int>(rsp.status) << std::dec << "\n";
                    exit_code = 1;
                    break;
                }
                if (rsp.payload.size() != chunk) {
                    std::cerr << "Read length mismatch @ 0x" << std::hex << (addr + offset)
                              << ": expected " << std::dec << chunk << ", got " << rsp.payload.size() << "\n";
                    exit_code = 1;
                    break;
                }
                std::memcpy(rd_buf.data() + offset, rsp.payload.data(), chunk);
                offset += chunk;
                ++frames;
            }
            auto t1 = std::chrono::steady_clock::now();

            if (exit_code == 0) {
                double sec  = std::chrono::duration<double>(t1 - t0).count();
                double mbps = (static_cast<double>(len) * 8.0) / (sec * 1e6);
                std::cout << "Read complete:  " << len << " bytes in " << frames << " frames ("
                          << std::fixed << std::setprecision(2) << (sec * 1000.0) << " ms, "
                          << mbps << " Mbps)\n";

                if (!out_file.empty()) {
                    if (!save_binary_file(out_file, rd_buf)) {
                        exit_code = 1;
                    } else {
                        std::cout << "Saved readback data to '" << out_file << "'\n";
                    }
                }

                if (exit_code == 0 && !ref_buf.empty()) {
                    size_t mismatches = 0;
                    size_t first_idx  = 0;
                    for (size_t i = 0; i < rd_buf.size(); ++i) {
                        if (rd_buf[i] != ref_buf[i]) {
                            if (mismatches == 0) first_idx = i;
                            ++mismatches;
                        }
                    }
                    if (mismatches == 0) {
                        std::cout << "Verify PASS: all " << rd_buf.size() << " bytes matched!\n";
                    } else {
                        std::cerr << "Verify FAIL: " << mismatches << " / " << rd_buf.size()
                                  << " bytes mismatched (first mismatch at offset +0x"
                                  << std::hex << first_idx << ": expected 0x"
                                  << static_cast<int>(ref_buf[first_idx]) << ", got 0x"
                                  << static_cast<int>(rd_buf[first_idx]) << std::dec << ")\n";
                        exit_code = 1;
                    }
                }
            }
        }
    }

    api.close_adapter(tx_adapter);
    api.close_adapter(rx_adapter);
    return exit_code;
}
