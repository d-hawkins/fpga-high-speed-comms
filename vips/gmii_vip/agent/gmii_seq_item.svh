`ifndef GMII_SEQ_ITEM_SVH
`define GMII_SEQ_ITEM_SVH

class gmii_seq_item extends uvm_sequence_item;
  // Ethernet frame bytes (Dest MAC + Src MAC + EtherType/Len + Payload; excludes Preamble/SFD & FCS)
  rand bit [7:0]     payload[$];
  rand int unsigned  ipg_cycles;      // Inter-Packet Gap in clock cycles after frame (default >= 12)
  rand bit           inject_crc_err;  // Corrupt FCS on transmit
  rand bit           inject_tx_er;    // Assert gmii_er during frame payload
  bit [31:0]         fcs;             // Computed or captured 32-bit Ethernet CRC
  bit                crc_error;       // Set by monitor/receiver if FCS check fails
  bit                er_detected;     // Set by monitor/receiver if gmii_er asserted during frame

  `uvm_object_utils_begin(gmii_seq_item)
    `uvm_field_queue_int(payload,        UVM_ALL_ON)
    `uvm_field_int(ipg_cycles,           UVM_ALL_ON)
    `uvm_field_int(inject_crc_err,       UVM_ALL_ON)
    `uvm_field_int(inject_tx_er,         UVM_ALL_ON)
    `uvm_field_int(fcs,                  UVM_ALL_ON)
    `uvm_field_int(crc_error,            UVM_ALL_ON)
    `uvm_field_int(er_detected,          UVM_ALL_ON)
  `uvm_object_utils_end

  constraint c_default_eth_frame {
    soft payload.size() >= 46;
    soft payload.size() <= 1500;
    soft ipg_cycles inside {[12:24]};
    soft inject_crc_err == 1'b0;
    soft inject_tx_er   == 1'b0;
  }

  function new(string name = "gmii_seq_item");
    super.new(name);
  endfunction

  // Standard IEEE 802.3 Ethernet CRC-32 (LSB-first polynomial 0xEDB88320)
  static function bit [31:0] calc_eth_crc32(const ref bit [7:0] data[$]);
    bit [31:0] crc = 32'hFFFF_FFFF;
    bit [7:0]  b;
    foreach (data[i]) begin
      b = data[i];
      for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
        if ((crc[0] ^ b[bit_idx]) == 1'b1) begin
          crc = (crc >> 1) ^ 32'hEDB8_8320;
        end else begin
          crc = (crc >> 1);
        end
      end
    end
    return ~crc;
  endfunction

  function string convert2string();
    return $sformatf("LEN=%0d FCS=0x%08h CRC_ERR=%0b ER=%0b IPG=%0d",
                     payload.size(), fcs, crc_error, er_detected, ipg_cycles);
  endfunction
endclass

`endif
