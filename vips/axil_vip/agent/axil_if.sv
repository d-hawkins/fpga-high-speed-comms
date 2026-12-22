`ifndef AXIL_IF_SV
`define AXIL_IF_SV

interface axil_if #(
  parameter string INST_NAME  = "axil_if",
  parameter int    ADDR_WIDTH = 32,
  parameter int    DATA_WIDTH = 32
) (
  input logic aclk,
  input logic aresetn
);
  import uvm_pkg::*;
  import axil_pkg::*;

  localparam int STRB_WIDTH = (DATA_WIDTH / 8) > 0 ? (DATA_WIDTH / 8) : 1;

  // Write Address Channel
  logic [ADDR_WIDTH-1:0] awaddr;
  logic [2:0]            awprot;
  logic                  awvalid;
  logic                  awready;

  // Write Data Channel
  logic [DATA_WIDTH-1:0] wdata;
  logic [STRB_WIDTH-1:0] wstrb;
  logic                  wvalid;
  logic                  wready;

  // Write Response Channel
  logic [1:0]            bresp;
  logic                  bvalid;
  logic                  bready;

  // Read Address Channel
  logic [ADDR_WIDTH-1:0] araddr;
  logic [2:0]            arprot;
  logic                  arvalid;
  logic                  arready;

  // Read Data Channel
  logic [DATA_WIDTH-1:0] rdata;
  logic [1:0]            rresp;
  logic                  rvalid;
  logic                  rready;

  class axil_concrete_accessor extends axil_accessor;
    function new(string name = "axil_concrete_accessor");
      super.new(name);
    endfunction

    virtual function string get_inst_name();
      return INST_NAME;
    endfunction

    virtual function int get_addr_width();
      return ADDR_WIDTH;
    endfunction

    virtual function int get_data_width();
      return DATA_WIDTH;
    endfunction

    virtual task reset_master();
      awaddr  <= '0;
      awprot  <= 3'b000;
      awvalid <= 1'b0;
      wdata   <= '0;
      wstrb   <= '0;
      wvalid  <= 1'b0;
      bready  <= 1'b0;
      araddr  <= '0;
      arprot  <= 3'b000;
      arvalid <= 1'b0;
      rready  <= 1'b0;
      wait (aresetn === 1'b1);
    endtask

    virtual task drive_txn(axil_seq_item tr);
      if (tr.op == AXIL_WRITE) begin
        fork
          begin
            repeat (tr.addr_delay) @(posedge aclk);
            @(posedge aclk);
            awaddr  <= tr.addr[ADDR_WIDTH-1:0];
            awprot  <= tr.prot;
            awvalid <= 1'b1;
            do @(posedge aclk); while (!(aresetn && awvalid && awready));
            awvalid <= 1'b0;
          end
          begin
            repeat (tr.data_delay) @(posedge aclk);
            @(posedge aclk);
            wdata  <= tr.data[DATA_WIDTH-1:0];
            wstrb  <= tr.wstrb[STRB_WIDTH-1:0];
            wvalid <= 1'b1;
            do @(posedge aclk); while (!(aresetn && wvalid && wready));
            wvalid <= 1'b0;
          end
        join

        repeat (tr.resp_delay) @(posedge aclk);
        @(posedge aclk);
        bready <= 1'b1;
        do @(posedge aclk); while (!(aresetn && bvalid && bready));
        tr.resp = axil_resp_e'(bresp);
        bready <= 1'b0;
      end else begin
        repeat (tr.addr_delay) @(posedge aclk);
        @(posedge aclk);
        araddr  <= tr.addr[ADDR_WIDTH-1:0];
        arprot  <= tr.prot;
        arvalid <= 1'b1;
        do @(posedge aclk); while (!(aresetn && arvalid && arready));
        arvalid <= 1'b0;

        repeat (tr.resp_delay) @(posedge aclk);
        @(posedge aclk);
        rready <= 1'b1;
        do @(posedge aclk); while (!(aresetn && rvalid && rready));
        tr.data = '0;
        tr.data[DATA_WIDTH-1:0] = rdata;
        tr.resp = axil_resp_e'(rresp);
        rready <= 1'b0;
      end
    endtask

    virtual task monitor_txn(output axil_seq_item tr);
      axil_seq_item wr_item;
      axil_seq_item rd_item;
      bit done = 1'b0;

      while (!done) begin
        @(posedge aclk);
        if (aresetn && awvalid && awready) begin
          if (wr_item == null) wr_item = axil_seq_item::type_id::create("mon_wr");
          wr_item.op   = AXIL_WRITE;
          wr_item.addr = '0;
          wr_item.addr[ADDR_WIDTH-1:0] = awaddr;
          wr_item.prot = awprot;
        end
        if (aresetn && wvalid && wready) begin
          if (wr_item == null) wr_item = axil_seq_item::type_id::create("mon_wr");
          wr_item.data  = '0;
          wr_item.wstrb = '0;
          wr_item.data[DATA_WIDTH-1:0]  = wdata;
          wr_item.wstrb[STRB_WIDTH-1:0] = wstrb;
        end
        if (aresetn && bvalid && bready && wr_item != null) begin
          wr_item.resp = axil_resp_e'(bresp);
          tr   = wr_item;
          done = 1'b1;
        end else if (aresetn && arvalid && arready) begin
          rd_item = axil_seq_item::type_id::create("mon_rd");
          rd_item.op   = AXIL_READ;
          rd_item.addr = '0;
          rd_item.addr[ADDR_WIDTH-1:0] = araddr;
          rd_item.prot = arprot;
        end else if (aresetn && rvalid && rready && rd_item != null) begin
          rd_item.data = '0;
          rd_item.data[DATA_WIDTH-1:0] = rdata;
          rd_item.resp = axil_resp_e'(rresp);
          tr   = rd_item;
          done = 1'b1;
        end
      end
    endtask
  endclass

  axil_concrete_accessor acc_inst;
  initial begin
    acc_inst = new($sformatf("%m.acc_inst"));
    uvm_config_db#(axil_accessor)::set(null, "*", INST_NAME, acc_inst);
    uvm_config_db#(axil_accessor)::set(null, "*", "acc", acc_inst);
  end

endinterface

`endif
