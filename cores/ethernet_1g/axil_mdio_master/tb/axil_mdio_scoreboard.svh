// ----------------------------------------------------------------------------
// axil_mdio_scoreboard.svh
//
// Reference model & checker for axil_mdio_master.
// Checks AXI4-Lite register behavior, MDIO Clause 22/45 frame generation,
// read data integrity, and no-ack status reporting.
// ----------------------------------------------------------------------------

`ifndef AXIL_MDIO_SCOREBOARD_SVH
`define AXIL_MDIO_SCOREBOARD_SVH

`uvm_analysis_imp_decl(_axil)
`uvm_analysis_imp_decl(_mdio)

class axil_mdio_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(axil_mdio_scoreboard)

  uvm_analysis_imp_axil #(axil_seq_item, axil_mdio_scoreboard) axil_imp;
  uvm_analysis_imp_mdio #(mdio_seq_item, axil_mdio_scoreboard) mdio_imp;

  // Shadow Register State
  bit        reg_en;
  bit        reg_c45_mode;
  bit        reg_pre_sup;
  bit [15:0] reg_clk_div;
  bit [1:0]  reg_op;
  bit [4:0]  reg_phy_addr;
  bit [4:0]  reg_reg_addr;
  bit [15:0] reg_wr_data;
  bit        reg_phy_rst_n;
  bit        reg_phy_int_en;
  bit        reg_mdio_irq_en;

  // Expected MDIO wire transactions queue
  mdio_seq_item exp_mdio_q[$];

  // Expected readback values from MDIO slave for checking RD_STATUS[15:0]
  bit        expect_no_ack;
  bit        has_pending_read;
  bit [15:0] last_mdio_read_data;

  // Statistics
  int unsigned axil_wr_cnt;
  int unsigned axil_rd_cnt;
  int unsigned mdio_frame_cnt;
  int unsigned checked_rd_cnt;

  function new(string name = "axil_mdio_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    axil_imp = new("axil_imp", this);
    mdio_imp = new("mdio_imp", this);
    reset_model();
  endfunction

  function void reset_model();
    reg_en               = 1'b0;
    reg_c45_mode         = 1'b0;
    reg_pre_sup          = 1'b0;
    reg_clk_div          = 16'd19;
    reg_op               = 2'b00;
    reg_phy_addr         = 5'd0;
    reg_reg_addr         = 5'd0;
    reg_wr_data          = 16'd0;
    reg_phy_rst_n        = 1'b0;
    reg_phy_int_en       = 1'b0;
    reg_mdio_irq_en      = 1'b0;
    expect_no_ack        = 1'b0;
    has_pending_read     = 1'b0;
    last_mdio_read_data  = 16'd0;
    exp_mdio_q.delete();
  endfunction

  // --------------------------------------------------------------------------
  // AXI4-Lite Monitor Callback
  // --------------------------------------------------------------------------
  virtual function void write_axil(axil_seq_item tr);
    logic [4:0]  addr = tr.addr[4:0];
    logic [31:0] data = tr.data[31:0];
    logic [3:0]  strb = tr.wstrb[3:0];

    if (tr.resp != AXIL_RESP_OKAY) begin
      `uvm_error("SCB_AXI_RESP", $sformatf("Unexpected AXI response %s on %s", tr.resp.name(), tr.convert2string()))
    end

    if (tr.op == AXIL_WRITE) begin
      axil_wr_cnt++;
      case (addr)
        REG_CTRL_CONFIG: begin
          if (strb[3]) begin
            reg_en       = data[31];
            reg_c45_mode = data[30];
            reg_pre_sup  = data[29];
          end
          if (strb[1]) reg_clk_div[15:8] = data[15:8];
          if (strb[0]) reg_clk_div[7:0]  = data[7:0];

          if (!reg_en && exp_mdio_q.size() > 0) begin
            `uvm_info("SCB", "reg_en cleared; flushing aborted MDIO expectations", UVM_MEDIUM)
            exp_mdio_q.delete();
          end
        end

        REG_ADDR_OP: begin
          if (strb[2]) reg_op       = data[17:16];
          if (strb[1]) reg_phy_addr = data[12:8];
          if (strb[0]) reg_reg_addr = data[4:0];

          if (reg_en) begin
            predict_mdio_frame();
          end
        end

        REG_WR_DATA: begin
          if (strb[1]) reg_wr_data[15:8] = data[15:8];
          if (strb[0]) reg_wr_data[7:0]  = data[7:0];
        end

        REG_PHY_CTRL_STAT: begin
          if (strb[3]) begin
            reg_phy_rst_n   = data[31];
            reg_phy_int_en  = data[30];
            reg_mdio_irq_en = data[29];
          end
        end

        default: ;
      endcase
    end else begin
      axil_rd_cnt++;
      check_axil_read(addr, data);
    end
  endfunction

  // --------------------------------------------------------------------------
  // Predict MDIO Frame Triggered by Write to ADDR_OP
  // --------------------------------------------------------------------------
  protected function void predict_mdio_frame();
    mdio_seq_item exp_tr = mdio_seq_item::type_id::create("exp_mdio");
    bit is_read;

    exp_tr.clause       = reg_c45_mode ? MDIO_CLAUSE_45 : MDIO_CLAUSE_22;
    exp_tr.op           = mdio_op_e'(reg_op);
    exp_tr.phy_addr     = reg_phy_addr;
    exp_tr.reg_dev_addr = reg_reg_addr;
    exp_tr.preamble_len = reg_pre_sup ? 0 : 32;

    is_read = reg_c45_mode ? reg_op[1] : (reg_op == 2'b10);

    if (!is_read) begin
      exp_tr.data      = reg_wr_data;
      has_pending_read = 1'b0;
    end else begin
      exp_tr.data      = 16'h0000; // Captured from wire during MDIO monitor callback
      has_pending_read = 1'b1;
    end

    exp_mdio_q.push_back(exp_tr);
  endfunction

  // --------------------------------------------------------------------------
  // Check AXI4-Lite Readback Values
  // --------------------------------------------------------------------------
  protected function void check_axil_read(logic [4:0] addr, logic [31:0] rdata);
    case (addr)
      REG_CTRL_CONFIG: begin
        logic [31:0] exp = {reg_en, reg_c45_mode, reg_pre_sup, 13'd0, reg_clk_div};
        if (rdata !== exp) begin
          `uvm_error("SCB_REG_MISMATCH", $sformatf("CTRL_CONFIG mismatch: got 0x%08h, exp 0x%08h", rdata, exp))
        end
      end

      REG_ADDR_OP: begin
        logic [31:0] exp = {14'd0, reg_op, 3'd0, reg_phy_addr, 3'd0, reg_reg_addr};
        if (rdata !== exp) begin
          `uvm_error("SCB_REG_MISMATCH", $sformatf("ADDR_OP mismatch: got 0x%08h, exp 0x%08h", rdata, exp))
        end
      end

      REG_WR_DATA: begin
        logic [31:0] exp = {16'd0, reg_wr_data};
        if (rdata !== exp) begin
          `uvm_error("SCB_REG_MISMATCH", $sformatf("WR_DATA mismatch: got 0x%08h, exp 0x%08h", rdata, exp))
        end
      end

      REG_RD_STATUS: begin
        bit busy   = rdata[BIT_STAT_BUSY];
        bit done   = rdata[BIT_STAT_DONE];
        bit no_ack = rdata[BIT_STAT_NO_ACK];
        logic [15:0] rd_val = rdata[15:0];

        if (!busy && done) begin
          if (no_ack !== expect_no_ack) begin
            `uvm_error("SCB_NO_ACK", $sformatf("RD_STATUS no_ack mismatch: got %0b, exp %0b", no_ack, expect_no_ack))
          end
          if (has_pending_read) begin
            if (rd_val !== last_mdio_read_data) begin
              `uvm_error("SCB_RD_DATA", $sformatf("RD_STATUS read data mismatch: got 0x%04h, exp 0x%04h", rd_val, last_mdio_read_data))
            end else begin
              checked_rd_cnt++;
              `uvm_info("SCB_PASS", $sformatf("Verified MDIO read data 0x%04h (no_ack=%0b)", rd_val, no_ack), UVM_HIGH)
            end
            has_pending_read = 1'b0;
          end
        end
      end

      REG_PHY_CTRL_STAT: begin
        if (rdata[31:29] !== {reg_phy_rst_n, reg_phy_int_en, reg_mdio_irq_en}) begin
          `uvm_error("SCB_REG_MISMATCH", $sformatf("PHY_CTRL_STAT upper bits mismatch: got %3b, exp %3b",
                     rdata[31:29], {reg_phy_rst_n, reg_phy_int_en, reg_mdio_irq_en}))
        end
      end

      default: ;
    endcase
  endfunction

  // --------------------------------------------------------------------------
  // MDIO Monitor Callback
  // --------------------------------------------------------------------------
  virtual function void write_mdio(mdio_seq_item tr);
    mdio_seq_item exp_tr;
    bit is_read;

    mdio_frame_cnt++;

    if (exp_mdio_q.size() == 0) begin
      `uvm_error("SCB_UNEXP_MDIO", $sformatf("Observed unexpected MDIO frame: %s", tr.convert2string()))
      return;
    end

    exp_tr = exp_mdio_q.pop_front();

    if (tr.clause !== exp_tr.clause) begin
      `uvm_error("SCB_MDIO_CLAUSE", $sformatf("Clause mismatch: got %s, exp %s", tr.clause.name(), exp_tr.clause.name()))
    end
    if (tr.op !== exp_tr.op) begin
      `uvm_error("SCB_MDIO_OP", $sformatf("OP mismatch: got %s, exp %s", tr.op.name(), exp_tr.op.name()))
    end
    if (tr.phy_addr !== exp_tr.phy_addr) begin
      `uvm_error("SCB_MDIO_PHY", $sformatf("PHY_ADDR mismatch: got 0x%02h, exp 0x%02h", tr.phy_addr, exp_tr.phy_addr))
    end
    if (tr.reg_dev_addr !== exp_tr.reg_dev_addr) begin
      `uvm_error("SCB_MDIO_REG", $sformatf("REG/DEV_ADDR mismatch: got 0x%02h, exp 0x%02h", tr.reg_dev_addr, exp_tr.reg_dev_addr))
    end

    is_read = (exp_tr.clause == MDIO_CLAUSE_45) ? exp_tr.op[1] : (exp_tr.op == MDIO_READ);

    if (!is_read) begin
      if (tr.data !== exp_tr.data) begin
        `uvm_error("SCB_MDIO_WDATA", $sformatf("MDIO write payload mismatch: got 0x%04h, exp 0x%04h", tr.data, exp_tr.data))
      end else begin
        `uvm_info("SCB_PASS", $sformatf("Verified MDIO write frame: %s", tr.convert2string()), UVM_HIGH)
      end
    end else begin
      // Capture what the slave drove on the wire to compare against RD_STATUS later
      last_mdio_read_data = tr.data;
      `uvm_info("SCB_CAPTURE", $sformatf("Captured MDIO read frame from wire: %s", tr.convert2string()), UVM_HIGH)
    end
  endfunction

  // --------------------------------------------------------------------------
  // End-of-Test Check
  // --------------------------------------------------------------------------
  virtual function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (exp_mdio_q.size() != 0) begin
      `uvm_error("SCB_PENDING", $sformatf("%0d expected MDIO frames were never observed on the bus!", exp_mdio_q.size()))
    end
    `uvm_info("SCB_SUMMARY", $sformatf("Summary: AXI_WR=%0d, AXI_RD=%0d, MDIO_FRAMES=%0d, VERIFIED_READS=%0d",
              axil_wr_cnt, axil_rd_cnt, mdio_frame_cnt, checked_rd_cnt), UVM_LOW)
  endfunction

endclass

`endif
