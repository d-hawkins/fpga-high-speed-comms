`ifndef MDIO_SCOREBOARD_SVH
`define MDIO_SCOREBOARD_SVH

class mdio_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(mdio_scoreboard)

  uvm_analysis_imp #(mdio_seq_item, mdio_scoreboard) item_collected_export;

  // Expected memory models: key = {phy_addr, reg_addr} for C22, {prt_addr, dev_addr, reg_addr} for C45
  logic [15:0] c22_expected_mem [int];
  logic [15:0] c45_expected_mem [int];
  logic [15:0] c45_addr_ptr     [int]; // Tracks active C45 address per {prt_addr, dev_addr}

  int unsigned write_count     = 0;
  int unsigned read_pass_count = 0;
  int unsigned read_fail_count = 0;

  // Event used by wait_for_reads() without XSIM task-argument sensitivity issues
  local event read_checked_ev;

  function new(string name = "mdio_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    item_collected_export = new("item_collected_export", this);
  endfunction

  // Called by tests to block until the expected number of reads have been checked
  virtual task wait_for_reads(int unsigned expected_reads);
    while ((read_pass_count + read_fail_count) < expected_reads) begin
      @(read_checked_ev);
    end
  endtask

  virtual function void write(mdio_seq_item tr);
    int key;
    int ptr_key;

    if (tr.clause == MDIO_CLAUSE_22) begin
      key = {tr.phy_addr, tr.reg_dev_addr};

      if (tr.op == MDIO_WRITE) begin
        c22_expected_mem[key] = tr.data;
        write_count++;
        `uvm_info("SCB_C22_WR", $sformatf("Captured C22 Write: PHY=0x%02h REG=0x%02h DATA=0x%04h",
                  tr.phy_addr, tr.reg_dev_addr, tr.data), UVM_MEDIUM)
      end
      else if (tr.op == MDIO_READ) begin
        if (!c22_expected_mem.exists(key)) begin
          `uvm_error("SCB_C22_RD", $sformatf("Read from uninitialized C22 location: PHY=0x%02h REG=0x%02h",
                     tr.phy_addr, tr.reg_dev_addr))
          read_fail_count++;
        end
        else if (tr.data === c22_expected_mem[key]) begin
          `uvm_info("SCB_C22_RD", $sformatf("PASS C22 Read: PHY=0x%02h REG=0x%02h EXP=0x%04h ACT=0x%04h",
                    tr.phy_addr, tr.reg_dev_addr, c22_expected_mem[key], tr.data), UVM_MEDIUM)
          read_pass_count++;
        end
        else begin
          `uvm_error("SCB_C22_RD", $sformatf("FAIL C22 Read: PHY=0x%02h REG=0x%02h EXP=0x%04h ACT=0x%04h",
                     tr.phy_addr, tr.reg_dev_addr, c22_expected_mem[key], tr.data))
          read_fail_count++;
        end
        -> read_checked_ev;
      end
    end
    else begin // MDIO_CLAUSE_45
      ptr_key = {tr.phy_addr, tr.reg_dev_addr};

      if (tr.op == MDIO_C45_ADDR) begin
        c45_addr_ptr[ptr_key] = tr.data;
        `uvm_info("SCB_C45_ADR", $sformatf("Captured C45 Addr: PRT=0x%02h DEV=0x%02h ADDR=0x%04h",
                  tr.phy_addr, tr.reg_dev_addr, tr.data), UVM_MEDIUM)
      end
      else if (tr.op == MDIO_WRITE) begin
        key = {tr.phy_addr, tr.reg_dev_addr, c45_addr_ptr[ptr_key]};
        c45_expected_mem[key] = tr.data;
        write_count++;
        `uvm_info("SCB_C45_WR", $sformatf("Captured C45 Write: PRT=0x%02h DEV=0x%02h ADDR=0x%04h DATA=0x%04h",
                  tr.phy_addr, tr.reg_dev_addr, c45_addr_ptr[ptr_key], tr.data), UVM_MEDIUM)
      end
      else if (tr.op inside {MDIO_READ, MDIO_C45_READ_INC}) begin
        key = {tr.phy_addr, tr.reg_dev_addr, c45_addr_ptr[ptr_key]};
        if (!c45_expected_mem.exists(key)) begin
          `uvm_error("SCB_C45_RD", $sformatf("Read from uninitialized C45 location: PRT=0x%02h DEV=0x%02h ADDR=0x%04h",
                     tr.phy_addr, tr.reg_dev_addr, c45_addr_ptr[ptr_key]))
          read_fail_count++;
        end
        else if (tr.data === c45_expected_mem[key]) begin
          `uvm_info("SCB_C45_RD", $sformatf("PASS C45 Read: PRT=0x%02h DEV=0x%02h ADDR=0x%04h EXP=0x%04h ACT=0x%04h",
                    tr.phy_addr, tr.reg_dev_addr, c45_addr_ptr[ptr_key], c45_expected_mem[key], tr.data), UVM_MEDIUM)
          read_pass_count++;
        end
        else begin
          `uvm_error("SCB_C45_RD", $sformatf("FAIL C45 Read: PRT=0x%02h DEV=0x%02h ADDR=0x%04h EXP=0x%04h ACT=0x%04h",
                     tr.phy_addr, tr.reg_dev_addr, c45_addr_ptr[ptr_key], c45_expected_mem[key], tr.data))
          read_fail_count++;
        end
        if (tr.op == MDIO_C45_READ_INC) begin
          c45_addr_ptr[ptr_key] = c45_addr_ptr[ptr_key] + 16'd1;
        end
        -> read_checked_ev;
      end
    end
  endfunction

  virtual function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB_REPORT", $sformatf("Scoreboard Summary: Writes=%0d, Reads Passed=%0d, Reads Failed=%0d",
              write_count, read_pass_count, read_fail_count), UVM_LOW)
    if (read_fail_count > 0 || read_pass_count == 0) begin
      `uvm_error("SCB_REPORT", "Scoreboard verification FAILED!")
    end
  endfunction
endclass

`endif
