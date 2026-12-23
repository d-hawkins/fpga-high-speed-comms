`ifndef MDIO_IF_SV
`define MDIO_IF_SV

interface mdio_if #(
  parameter string INST_NAME       = "mdio_if",
  parameter time   MDC_HALF_PERIOD = 20ns // 25 MHz default MDC
) (
  input logic rst_n
);
  import uvm_pkg::*;
  import mdio_pkg::*;

  wire mdc;
  tri1 mdio; // IEEE 802.3 weak pull-up when all drivers are High-Z

  // Separate driver signals for Master and Slave to avoid contention
  logic mst_mdc_val  = 1'b0;
  logic mst_mdc_oe   = 1'b0;
  logic mst_mdio_val = 1'b1;
  logic mst_mdio_oe  = 1'b0;

  logic slv_mdio_val = 1'b1;
  logic slv_mdio_oe  = 1'b0;

  assign mdc  = mst_mdc_oe  ? mst_mdc_val  : 1'bz;
  assign mdio = mst_mdio_oe ? mst_mdio_val : (slv_mdio_oe ? slv_mdio_val : 1'bz);

  // Concrete Accessor Class
  class mdio_concrete_accessor extends mdio_accessor;
    // Internal slave memory model for immediate read response during frame
    local logic [15:0] slv_c22_mem [bit [9:0]];
    local logic [15:0] slv_c45_mem [bit [25:0]];
    local logic [15:0] slv_c45_ptr [bit [9:0]];

    function new(string name = "mdio_concrete_accessor");
      super.new(name);
    endfunction

    virtual function string get_inst_name();
      return INST_NAME;
    endfunction

    virtual task reset_bus(mdio_mode_e mode);
      if (mode == MDIO_MODE_MASTER) begin
        mst_mdc_val  <= 1'b0;
        mst_mdc_oe   <= 1'b1;
        mst_mdio_val <= 1'b1;
        mst_mdio_oe  <= 1'b0;
      end else if (mode == MDIO_MODE_SLAVE) begin
        slv_mdio_val <= 1'b0;
        slv_mdio_oe  <= 1'b0;
      end
      wait (rst_n === 1'b1);
    endtask

    // Helper: Pulse one MDC clock cycle and drive/sample MDIO
    local task tick_master(input logic tx_bit, input logic oe, output logic rx_bit);
      mst_mdio_val <= tx_bit;
      mst_mdio_oe  <= oe;
      mst_mdc_val  <= 1'b0;
      #(MDC_HALF_PERIOD);
      mst_mdc_val  <= 1'b1;
      #1ps;
      rx_bit        = mdio;
      #(MDC_HALF_PERIOD - 1ps);
      mst_mdc_val  <= 1'b0;
    endtask

    // Master Transaction Execution (Clause 22 & Clause 45)
    virtual task exec_master_tx(mdio_seq_item tr);
      logic dummy;
      logic [1:0] st_bits;
      logic is_read;

      st_bits = (tr.clause == MDIO_CLAUSE_22) ? 2'b01 : 2'b00;
      is_read = (tr.op inside {MDIO_READ, MDIO_C45_READ_INC});

      repeat (tr.preamble_len) tick_master(1'b1, 1'b1, dummy);

      tick_master(st_bits[1], 1'b1, dummy);
      tick_master(st_bits[0], 1'b1, dummy);

      tick_master(tr.op[1], 1'b1, dummy);
      tick_master(tr.op[0], 1'b1, dummy);

      for (int i = 4; i >= 0; i--) tick_master(tr.phy_addr[i], 1'b1, dummy);
      for (int i = 4; i >= 0; i--) tick_master(tr.reg_dev_addr[i], 1'b1, dummy);

      if (is_read) begin
        tick_master(1'b0, 1'b0, dummy);
        tick_master(1'b0, 1'b0, dummy);
      end else begin
        tick_master(1'b1, 1'b1, dummy);
        tick_master(1'b0, 1'b1, dummy);
      end

      for (int i = 15; i >= 0; i--) begin
        if (is_read) begin
          tick_master(1'b0, 1'b0, tr.data[i]);
        end else begin
          tick_master(tr.data[i], 1'b1, dummy);
        end
      end

      mst_mdio_oe <= 1'b0;
      #(MDC_HALF_PERIOD);
    endtask

    // Slave Transaction Execution (Responds with stored register values)
    virtual task exec_slave_rx_tx(mdio_seq_item tr);
      logic [1:0] st_bits, op_bits;
      logic [4:0] phy, reg_dev;
      bit is_read;
      bit [9:0]  dev_key;
      bit [15:0] c45_addr_ptr;
      bit [25:0] full_c45_key;

      slv_mdio_oe <= 1'b0;

      // Wait for Start bit ('0' following preamble '1's)
      do begin
        @(posedge mdc);
      end while (mdio !== 1'b0 || rst_n !== 1'b1);

      st_bits[1] = 1'b0;
      @(posedge mdc);
      st_bits[0] = mdio;

      for (int i = 1; i >= 0; i--) begin @(posedge mdc); op_bits[i] = mdio; end
      for (int i = 4; i >= 0; i--) begin @(posedge mdc); phy[i]     = mdio; end
      for (int i = 4; i >= 0; i--) begin @(posedge mdc); reg_dev[i] = mdio; end

      tr.clause       = (st_bits == 2'b01) ? MDIO_CLAUSE_22 : MDIO_CLAUSE_45;
      tr.op           = mdio_op_e'(op_bits);
      tr.phy_addr     = phy;
      tr.reg_dev_addr = reg_dev;

      // Ignore frame if this slave does not own the addressed PHY/PRTAD
      if (!phy_addr_mask[phy]) begin
        repeat (18) @(posedge mdc); // 2 TA + 16 Data clocks in High-Z
        tr.data = 16'hFFFF;
        return;
      end

      is_read      = (tr.op inside {MDIO_READ, MDIO_C45_READ_INC});
      dev_key      = {phy, reg_dev};
      c45_addr_ptr = slv_c45_ptr.exists(dev_key) ? slv_c45_ptr[dev_key] : 16'h0000;

      // Lookup read data before Turnaround finishes
      if (is_read) begin
        if (tr.clause == MDIO_CLAUSE_22) begin
          tr.data = slv_c22_mem.exists(dev_key) ? slv_c22_mem[dev_key] : 16'hDEAD;
        end else begin
          full_c45_key = {phy, reg_dev, c45_addr_ptr};
          tr.data = slv_c45_mem.exists(full_c45_key) ? slv_c45_mem[full_c45_key] : 16'hBEEF;
        end
      end

      // Turnaround (2 clocks)
      @(posedge mdc);
      if (is_read) begin
        @(negedge mdc);
        slv_mdio_val <= 1'b0;
        slv_mdio_oe  <= 1'b1;
        @(posedge mdc);

        for (int i = 15; i >= 0; i--) begin
          @(negedge mdc);
          slv_mdio_val <= tr.data[i];
          @(posedge mdc);
        end
        @(negedge mdc);
        slv_mdio_oe <= 1'b0;

        if (tr.clause == MDIO_CLAUSE_45 && tr.op == MDIO_C45_READ_INC) begin
          slv_c45_ptr[dev_key] = c45_addr_ptr + 16'd1;
        end
      end else begin
        @(posedge mdc);
        for (int i = 15; i >= 0; i--) begin
          @(posedge mdc);
          tr.data[i] = mdio;
        end

        if (tr.clause == MDIO_CLAUSE_22) begin
          slv_c22_mem[dev_key] = tr.data;
        end else begin
          if (tr.op == MDIO_C45_ADDR) begin
            slv_c45_ptr[dev_key] = tr.data;
          end else if (tr.op == MDIO_WRITE) begin
            full_c45_key = {phy, reg_dev, c45_addr_ptr};
            slv_c45_mem[full_c45_key] = tr.data;
          end
        end
      end
    endtask


    // Passive Monitor Transaction Capture
    virtual task monitor_tx(output mdio_seq_item tr);
      logic [1:0] st_bits, op_bits;
      logic [4:0] phy, reg_dev;
      logic [15:0] payload;

      do begin
        @(posedge mdc);
      end while (mdio !== 1'b0 || rst_n !== 1'b1);

      st_bits[1] = 1'b0;
      @(posedge mdc);
      st_bits[0] = mdio;

      for (int i = 1; i >= 0; i--) begin @(posedge mdc); op_bits[i] = mdio; end
      for (int i = 4; i >= 0; i--) begin @(posedge mdc); phy[i]     = mdio; end
      for (int i = 4; i >= 0; i--) begin @(posedge mdc); reg_dev[i] = mdio; end

      repeat (2) @(posedge mdc);

      for (int i = 15; i >= 0; i--) begin
        @(posedge mdc);
        #1ps;
        payload[i] = mdio;
      end

      tr = mdio_seq_item::type_id::create("mon_tr");
      tr.clause       = (st_bits == 2'b01) ? MDIO_CLAUSE_22 : MDIO_CLAUSE_45;
      tr.op           = mdio_op_e'(op_bits);
      tr.phy_addr     = phy;
      tr.reg_dev_addr = reg_dev;
      tr.data         = payload;
    endtask
  endclass

  mdio_concrete_accessor acc_inst;
  initial begin
    acc_inst = new($sformatf("%m.acc_inst"));
    uvm_config_db#(mdio_accessor)::set(null, "*", INST_NAME, acc_inst);
    uvm_config_db#(mdio_accessor)::set(null, "*", "acc", acc_inst);
  end

endinterface

`endif
