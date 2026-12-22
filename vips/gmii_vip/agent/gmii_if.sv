`ifndef GMII_IF_SV
`define GMII_IF_SV

interface gmii_if #(
  parameter string INST_NAME = "gmii_if"
) (
  input logic clk,
  input logic clk_en, // Tie to 1'b1 for standard 125/25/2.5 MHz clocks, or connect PG047 sgmii_clk_en
  input logic rst_n
);
  import uvm_pkg::*;
  import gmii_pkg::*;

  wire [7:0] data;
  wire       en;
  wire       er;

  logic       drv_active = 1'b0;
  logic [7:0] drv_data   = 8'h00;
  logic       drv_en     = 1'b0;
  logic       drv_er     = 1'b0;

  assign data = drv_active ? drv_data : 8'hzz;
  assign en   = drv_active ? drv_en   : 1'bz;
  assign er   = drv_active ? drv_er   : 1'bz;

  class gmii_concrete_accessor extends gmii_accessor;
    function new(string name = "gmii_concrete_accessor");
      super.new(name);
    endfunction

    virtual function string get_inst_name();
      return INST_NAME;
    endfunction

    local task wait_tick();
      do begin
        @(posedge clk);
      end while (!(rst_n && clk_en));
    endtask

    virtual task reset_bus();
      drv_active <= 1'b1;
      drv_data   <= 8'h00;
      drv_en     <= 1'b0;
      drv_er     <= 1'b0;
      wait (rst_n === 1'b1);
    endtask

    local task drive_octet(input logic [7:0] octet, input logic err_bit, input gmii_speed_e speed);
      if (speed == GMII_SPEED_1000M) begin
        wait_tick();
        drv_data <= octet;
        drv_en   <= 1'b1;
        drv_er   <= err_bit;
      end else begin
        wait_tick();
        drv_data <= {4'h0, octet[3:0]};
        drv_en   <= 1'b1;
        drv_er   <= err_bit;

        wait_tick();
        drv_data <= {4'h0, octet[7:4]};
        drv_en   <= 1'b1;
        drv_er   <= err_bit;
      end
    endtask

    virtual task send_frame(gmii_seq_item tr, gmii_speed_e speed);
      logic [31:0] fcs_val;
      int mid_idx;

      fcs_val = tr.fcs;
      mid_idx = tr.payload.size() / 2;

      repeat (7) drive_octet(8'h55, 1'b0, speed);
      drive_octet(8'hD5, 1'b0, speed);

      foreach (tr.payload[i]) begin
        logic err_flag = (tr.inject_tx_er && (i == mid_idx));
        drive_octet(tr.payload[i], err_flag, speed);
      end

      drive_octet(fcs_val[7:0],   1'b0, speed);
      drive_octet(fcs_val[15:8],  1'b0, speed);
      drive_octet(fcs_val[23:16], 1'b0, speed);
      drive_octet(fcs_val[31:24], 1'b0, speed);

      wait_tick();
      drv_data <= 8'h00;
      drv_en   <= 1'b0;
      drv_er   <= 1'b0;

      repeat (tr.ipg_cycles > 0 ? tr.ipg_cycles - 1 : 0) begin
        wait_tick();
      end
    endtask

    virtual task monitor_frame(output gmii_seq_item tr, input gmii_speed_e speed);
      bit [7:0]  raw_bytes[$];
      bit [7:0]  cur_octet;
      bit        saw_er = 1'b0;
      bit        sfd_found = 1'b0;
      bit [31:0] exp_fcs;
      int        total_len;

      do begin
        wait_tick();
      end while (!en);

      while (en) begin
        if (speed == GMII_SPEED_1000M) begin
          cur_octet = data;
          if (er) saw_er = 1'b1;
          raw_bytes.push_back(cur_octet);
          wait_tick();
        end else begin
          cur_octet[3:0] = data[3:0];
          if (er) saw_er = 1'b1;
          wait_tick();
          if (!en) break;
          cur_octet[7:4] = data[3:0];
          if (er) saw_er = 1'b1;
          raw_bytes.push_back(cur_octet);
          wait_tick();
        end
      end

      while (raw_bytes.size() > 0 && !sfd_found) begin
        bit [7:0] b = raw_bytes.pop_front();
        if (b == 8'hD5) sfd_found = 1'b1;
      end

      tr = gmii_seq_item::type_id::create("mon_gmii_frame");
      tr.er_detected = saw_er;

      total_len = raw_bytes.size();
      if (sfd_found && total_len >= 4) begin
        tr.fcs[7:0]   = raw_bytes[total_len - 4];
        tr.fcs[15:8]  = raw_bytes[total_len - 3];
        tr.fcs[23:16] = raw_bytes[total_len - 2];
        tr.fcs[31:24] = raw_bytes[total_len - 1];

        for (int i = 0; i < total_len - 4; i++) begin
          tr.payload.push_back(raw_bytes[i]);
        end

        exp_fcs = gmii_seq_item::calc_eth_crc32(tr.payload);
        tr.crc_error = (tr.fcs !== exp_fcs);
      end else begin
        tr.crc_error = 1'b1;
      end
    endtask
  endclass

  gmii_concrete_accessor acc_inst;
  initial begin
    acc_inst = new($sformatf("%m.acc_inst"));
    uvm_config_db#(gmii_accessor)::set(null, "*", INST_NAME, acc_inst);
    uvm_config_db#(gmii_accessor)::set(null, "*", "acc", acc_inst);
  end

endinterface

`endif
