`ifndef SGMII_IF_SV
`define SGMII_IF_SV

interface sgmii_if #(
  parameter string INST_NAME = "sgmii_if"
) (
  input logic clk625_p,
  input logic clk625_n,
  input logic rst_n
);
  import uvm_pkg::*;
  import sgmii_pkg::*;

  wire serial_p;
  wire serial_n;

  logic drv_active   = 1'b0;
  logic drv_serial_p = 1'b0;
  logic drv_serial_n = 1'b1;

  assign serial_p = drv_active ? drv_serial_p : 1'bz;
  assign serial_n = drv_active ? drv_serial_n : 1'bz;

  // Internal BFM configuration and state
  sgmii_speed_e cfg_speed      = SGMII_SPEED_1000M;
  bit           cfg_enable_an  = 1'b1;
  logic [15:0]  cfg_an_reg     = 16'h9801;
  bit           tx_configured  = 1'b0;
  bit           tx_hold_an     = 1'b0;
  bit           restart_an_req = 1'b0;
  bit           link_up        = 1'b0;
  bit           rx_comma_sync  = 1'b0;

  sgmii_seq_item tx_frame_q[$];
  event          tx_frame_done_ev;

  function automatic int get_rep_factor(sgmii_speed_e spd);
    case (spd)
      SGMII_SPEED_1000M: return 1;
      SGMII_SPEED_100M:  return 10;
      SGMII_SPEED_10M:   return 100;
      default:           return 1;
    endcase
  endfunction

  // ===========================================================================
  // Continuous 1.25 Gbps DDR Transmitter
  // ===========================================================================
  logic tx_rd   = 1'b0;
  bit   tx_even = 1'b1; // Tracks IEEE 802.3 Clause 36 even/odd code-group boundary

  task automatic tx_shift_10b(input logic [9:0] code10);
    for (int i = 0; i < 10; i += 2) begin
      @(posedge clk625_p);
      drv_serial_p <= code10[i];
      drv_serial_n <= ~code10[i];
      @(negedge clk625_p);
      drv_serial_p <= code10[i+1];
      drv_serial_n <= ~code10[i+1];
    end
  endtask

  task automatic tx_send_octet(input logic [7:0] oct, input logic is_k, input int rep);
    logic [9:0] c10;
    repeat (rep) begin
      c10 = sgmii_8b10b_codec::encode(oct, is_k, tx_rd);
      tx_shift_10b(c10);
      tx_even = ~tx_even;
    end
  endtask

  task automatic tx_send_idle_pair();
    tx_send_octet(K28_5, 1'b1, 1);
    if (tx_rd == 1'b1) begin
      tx_send_octet(D5_6,  1'b0, 1);
    end else begin
      tx_send_octet(D16_2, 1'b0, 1);
    end
  endtask

  task automatic tx_send_config_sets(input logic [15:0] reg_val);
    // /C1/ = /K28.5/D21.5/reg[7:0]/reg[15:8]
    tx_send_octet(K28_5,         1'b1, 1);
    tx_send_octet(D21_5,         1'b0, 1);
    tx_send_octet(reg_val[7:0],  1'b0, 1);
    tx_send_octet(reg_val[15:8], 1'b0, 1);

    // /C2/ = /K28.5/D2.2/reg[7:0]/reg[15:8]
    tx_send_octet(K28_5,         1'b1, 1);
    tx_send_octet(D2_2,          1'b0, 1);
    tx_send_octet(reg_val[7:0],  1'b0, 1);
    tx_send_octet(reg_val[15:8], 1'b0, 1);
  endtask

  task automatic tx_run_an_exchange();
    // Phase A: Advertise capability with Ack = 0 (> 131.072 us PG047 EXAMPLE_SIMULATION link timer)
    repeat (2200) begin
      tx_send_config_sets(cfg_an_reg & 16'hBFFF);
    end
    // Phase B: Advertise capability with Ack = 1 (> 131.072 us PG047 COMPLETE_ACKNOWLEDGE timer)
    repeat (2200) begin
      tx_send_config_sets(cfg_an_reg | 16'h4000);
    end
    while (tx_hold_an) begin
      tx_send_config_sets(cfg_an_reg | 16'h4000);
    end
  endtask

  initial begin
    drv_serial_p <= 1'b0;
    drv_serial_n <= 1'b1;
    tx_even       = 1'b1;
    wait (rst_n === 1'b1 && tx_configured === 1'b1);

    // 1. Optional initial SGMII Auto-Negotiation Exchange (/C1/ and /C2/)
    if (cfg_enable_an) begin
      tx_run_an_exchange();
    end else begin
      repeat (16) begin
        tx_send_idle_pair();
      end
    end

    link_up = 1'b1;

    // 2. Main Link Loop: Handle on-demand AN restarts, queued frames, or /I1/I2/ idles
    forever begin
      if (restart_an_req) begin
        restart_an_req = 1'b0;
        link_up        = 1'b0;
        tx_run_an_exchange();
        link_up        = 1'b1;
      end else if (tx_frame_q.size() > 0) begin
        sgmii_seq_item tr;
        int rep;
        tr  = tx_frame_q.pop_front();
        rep = get_rep_factor(cfg_speed);

        // /S/ Start-of-Packet (/K27.7/) - transmitted once at 1.25 Gbps line rate
        tx_send_octet(K27_7, 1'b1, 1);

        // 7-byte Preamble (0x55) + 1-byte SFD (0xD5) - replicated 'rep' times for 1000/100/10 Mbps
        repeat (7) tx_send_octet(8'h55, 1'b0, rep);
        tx_send_octet(8'hD5, 1'b0, rep);

        // Ethernet Payload - replicated 'rep' times (inject /V/ = K30.7 if requested)
        foreach (tr.payload[i]) begin
          if (tr.inject_tx_er && (i == (tr.payload.size() / 2))) begin
            tx_send_octet(K30_7, 1'b1, rep);
          end else begin
            tx_send_octet(tr.payload[i], 1'b0, rep);
          end
        end

        // 4-byte FCS (LSB byte first) - replicated 'rep' times
        tx_send_octet(tr.fcs[7:0],   1'b0, rep);
        tx_send_octet(tr.fcs[15:8],  1'b0, rep);
        tx_send_octet(tr.fcs[23:16], 1'b0, rep);
        tx_send_octet(tr.fcs[31:24], 1'b0, rep);

        // /T/ End-of-Packet (/K29.7/) + /R/ Carrier Extend (/K23.7/) spanning full 'rep' symbol period
        tx_send_octet(K29_7, 1'b1, 1);
        tx_send_octet(K23_7, 1'b1, (rep > 1) ? (rep - 1) : 1);
        if (!tx_even) begin
          tx_send_octet(K23_7, 1'b1, 1);
        end

        // Enforce Inter-Packet Gap using /I1/I2/ idle pairs (minimum 8 pairs = 16 octets)
        repeat ((tr.ipg_cycles < 16 ? 16 : tr.ipg_cycles + 1) / 2) begin
          tx_send_idle_pair();
        end

        -> tx_frame_done_ev;
      end else begin
        tx_send_idle_pair();
      end
    end
  end

  // ===========================================================================
  // 1.25 Gbps DDR Receiver & Comma Aligner
  // ===========================================================================
  logic [9:0] rx_shift_reg = 10'b0;
  logic [7:0] rx_octet_mbx[$];
  bit         rx_is_k_mbx[$];
  event       rx_symbol_ev;

  initial begin
    int bit_cnt;
    logic cur_bit;
    logic [7:0] dec_d;
    logic dec_k;

    bit_cnt = 0;
    wait (rst_n === 1'b1);

    forever begin
      // Sample center of even UI (400 ps after posedge clk625_p)
      @(posedge clk625_p);
      #400ps;
      cur_bit = serial_p;
      rx_shift_reg = {cur_bit, rx_shift_reg[9:1]};
      if (!rx_comma_sync) begin
        if (rx_shift_reg == 10'h17C || rx_shift_reg == 10'h283) begin
          rx_comma_sync = 1'b1;
          bit_cnt = 0;
          if (sgmii_8b10b_codec::decode(rx_shift_reg, dec_d, dec_k)) begin
            rx_octet_mbx.push_back(dec_d);
            rx_is_k_mbx.push_back(dec_k);
            -> rx_symbol_ev;
          end
        end
      end else begin
        bit_cnt++;
        if (bit_cnt == 10) begin
          bit_cnt = 0;
          if (sgmii_8b10b_codec::decode(rx_shift_reg, dec_d, dec_k)) begin
            rx_octet_mbx.push_back(dec_d);
            rx_is_k_mbx.push_back(dec_k);
            -> rx_symbol_ev;
          end
        end
      end

      // Sample center of odd UI (400 ps after negedge clk625_p)
      @(negedge clk625_p);
      #400ps;
      cur_bit = serial_p;
      rx_shift_reg = {cur_bit, rx_shift_reg[9:1]};
      if (!rx_comma_sync) begin
        if (rx_shift_reg == 10'h17C || rx_shift_reg == 10'h283) begin
          rx_comma_sync = 1'b1;
          bit_cnt = 0;
          if (sgmii_8b10b_codec::decode(rx_shift_reg, dec_d, dec_k)) begin
            rx_octet_mbx.push_back(dec_d);
            rx_is_k_mbx.push_back(dec_k);
            -> rx_symbol_ev;
          end
        end
      end else begin
        bit_cnt++;
        if (bit_cnt == 10) begin
          bit_cnt = 0;
          if (sgmii_8b10b_codec::decode(rx_shift_reg, dec_d, dec_k)) begin
            rx_octet_mbx.push_back(dec_d);
            rx_is_k_mbx.push_back(dec_k);
            -> rx_symbol_ev;
          end
        end
      end
    end
  end

  // ===========================================================================
  // Concrete Accessor Class
  // ===========================================================================
  class sgmii_concrete_accessor extends sgmii_accessor;
    function new(string name = "sgmii_concrete_accessor");
      super.new(name);
    endfunction

    virtual function string get_inst_name();
      return INST_NAME;
    endfunction

    virtual task configure_link(sgmii_speed_e speed, bit enable_an, logic [15:0] an_cfg_reg, bit is_master = 1'b1);
      cfg_speed     = speed;
      cfg_enable_an = enable_an;
      cfg_an_reg    = an_cfg_reg;
      if (is_master) begin
        drv_active    <= 1'b1;
        tx_configured <= 1'b1;
      end
    endtask

    virtual function void set_an_hold(bit hold);
      tx_hold_an = hold;
    endfunction

    virtual task restart_an();
      restart_an_req = 1'b1;
    endtask

    virtual task wait_link_up();
      wait (link_up === 1'b1);
    endtask

    virtual task send_frame(sgmii_seq_item tr);
      tx_frame_q.push_back(tr);
      @(tx_frame_done_ev);
    endtask

    local task get_next_rx_symbol(output logic [7:0] oct, output bit is_k);
      while (rx_octet_mbx.size() == 0) begin
        @(rx_symbol_ev);
      end
      oct  = rx_octet_mbx.pop_front();
      is_k = rx_is_k_mbx.pop_front();
    endtask

    virtual task monitor_frame(output sgmii_seq_item tr);
      logic [7:0] oct;
      bit         is_k;
      bit [7:0]   raw_bytes[$];
      bit         sfd_found   = 1'b0;
      bit         saw_eop     = 1'b0;
      bit         saw_er      = 1'b0;
      bit         saw_rep_err = 1'b0;
      bit [31:0]  exp_fcs;
      int         total_len;
      int         rep;

      // 1. Wait for Start-of-Packet (/S/ = K27_7)
      do begin
        get_next_rx_symbol(oct, is_k);
      end while (!(is_k && oct == K27_7));

      rep = get_rep_factor(cfg_speed);

      // 2. Advance symbol-by-symbol through 0x55 preamble until the exact 1st symbol of SFD (0xD5)
      //    so our 'rep'-symbol window locks onto the transmitter's sgmii_clk_en phase boundary.
      while (!saw_eop && !sfd_found) begin
        get_next_rx_symbol(oct, is_k);
        if (is_k && oct == K29_7) begin
          saw_eop = 1'b1;
        end else if (is_k && oct == K30_7) begin
          saw_er = 1'b1;
        end else if (!is_k && oct == 8'hD5) begin
          sfd_found = 1'b1;
          // Verify the remaining (rep - 1) symbols of SFD (0xD5) match
          repeat (rep - 1) begin
            logic [7:0] dup_oct;
            bit dup_k;
            get_next_rx_symbol(dup_oct, dup_k);
            if (dup_k && dup_oct == K29_7) begin
              saw_eop = 1'b1;
              break;
            end
            if (dup_oct !== 8'hD5 || dup_k !== 1'b0) begin
              saw_rep_err = 1'b1;
            end
          end
        end
      end

      // 3. Collect SFD-aligned payload & FCS octets until End-of-Packet (/T/ = K29_7)
      while (!saw_eop) begin
        get_next_rx_symbol(oct, is_k);
        if (is_k && oct == K29_7) begin
          break;
        end
        if (is_k && oct == K30_7) begin
          saw_er = 1'b1;
        end
        if (!is_k) begin
          raw_bytes.push_back(oct);
        end
        repeat (rep - 1) begin
          logic [7:0] dup_oct;
          bit dup_k;
          get_next_rx_symbol(dup_oct, dup_k);
          if (dup_k && dup_oct == K29_7) begin
            saw_eop = 1'b1;
            break;
          end
          if (dup_k && dup_oct == K30_7) begin
            saw_er = 1'b1;
          end
          if (!is_k && (dup_oct !== oct || dup_k !== is_k)) begin
            saw_rep_err = 1'b1;
          end
        end
      end

      tr = sgmii_seq_item::type_id::create("mon_sgmii_frame");
      tr.er_detected = saw_er;
      tr.rep_error   = saw_rep_err;
      total_len      = raw_bytes.size();

      if (sfd_found && total_len >= 4) begin
        tr.fcs[7:0]   = raw_bytes[total_len - 4];
        tr.fcs[15:8]  = raw_bytes[total_len - 3];
        tr.fcs[23:16] = raw_bytes[total_len - 2];
        tr.fcs[31:24] = raw_bytes[total_len - 1];

        for (int i = 0; i < total_len - 4; i++) begin
          tr.payload.push_back(raw_bytes[i]);
        end

        exp_fcs = sgmii_seq_item::calc_eth_crc32(tr.payload);
        tr.crc_error = (tr.fcs !== exp_fcs);
      end else begin
        tr.crc_error = 1'b1;
      end
    endtask
  endclass

  sgmii_concrete_accessor acc_inst;
  initial begin
    acc_inst = new($sformatf("%m.acc_inst"));
    uvm_config_db#(sgmii_accessor)::set(null, "", INST_NAME, acc_inst);
    uvm_config_db#(sgmii_accessor)::set(null, "", "acc", acc_inst);
  end
endinterface
`endif
