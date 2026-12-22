`ifndef SGMII_SEQ_ITEM_SVH
`define SGMII_SEQ_ITEM_SVH

class sgmii_seq_item extends uvm_sequence_item;
  // Frame payload (Dst MAC + Src MAC + EtherType/Len + Client Data, 46..1500 bytes)
  rand bit [7:0]      payload[$];

  // Inter-Packet Gap in 125 MHz octet cycles (minimum 12 per IEEE 802.3)
  rand int unsigned   ipg_cycles;

  // Error injection controls (Driver)
  rand bit            inject_crc_err = 1'b0; // Corrupt FCS when set
  rand bit            inject_tx_er   = 1'b0; // Inject /V/ (K30.7) symbol mid-frame when set

  // Computed / Captured FCS and Status Flags (Driver & Monitor)
  bit [31:0]          fcs;                   // 4-byte Ethernet CRC-32
  bit                 crc_error      = 1'b0; // Set by monitor when received FCS != calculated CRC
  bit                 er_detected    = 1'b0; // Set by monitor if /V/ (K30.7) error code observed
  bit                 rep_error      = 1'b0; // Set by monitor if 100M/10M symbol replication mismatches

  constraint c_default {
    payload.size() inside {[46:1500]};
    ipg_cycles     inside {[12:40]};
    soft inject_crc_err == 1'b0;
    soft inject_tx_er   == 1'b0;
  }

  `uvm_object_utils_begin(sgmii_seq_item)
    `uvm_field_queue_int(payload,        UVM_ALL_ON)
    `uvm_field_int(ipg_cycles,           UVM_ALL_ON)
    `uvm_field_int(inject_crc_err,       UVM_ALL_ON)
    `uvm_field_int(inject_tx_er,         UVM_ALL_ON)
    `uvm_field_int(fcs,                  UVM_ALL_ON)
    `uvm_field_int(crc_error,            UVM_ALL_ON)
    `uvm_field_int(er_detected,          UVM_ALL_ON)
    `uvm_field_int(rep_error,            UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "sgmii_seq_item");
    super.new(name);
  endfunction

  // Standard IEEE 802.3 Ethernet CRC-32 (polynomial 0x04C11DB7, reflected 0xEDB88320)
  static function bit [31:0] calc_eth_crc32(const ref bit [7:0] data[$]);
    bit [31:0] crc = 32'hFFFFFFFF;
    foreach (data[i]) begin
      crc ^= {24'h0, data[i]};
      for (int b = 0; b < 8; b++) begin
        if (crc[0]) crc = (crc >> 1) ^ 32'hEDB88320;
        else        crc = (crc >> 1);
      end
    end
    return ~crc;
  endfunction

  function void post_randomize();
    fcs = calc_eth_crc32(payload);
    if (inject_crc_err) begin
      fcs ^= 32'h000000FF;
    end
  endfunction

  virtual function string convert2string();
    return $sformatf("len=%0d fcs=0x%08h crc_err=%0b er=%0b rep_err=%0b ipg=%0d",
                     payload.size(), fcs, crc_error, er_detected, rep_error, ipg_cycles);
  endfunction
endclass

`endif

