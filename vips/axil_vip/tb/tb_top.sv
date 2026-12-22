`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  import axil_pkg::*;
  import axil_tb_pkg::*;

  logic aclk    = 1'b0;
  logic aresetn = 1'b0;

  always #4ns aclk = ~aclk;

  initial begin
    aresetn = 1'b0;
    #40ns;
    aresetn = 1'b1;
  end

  axil_if #(
    .INST_NAME  ("axil_if"),
    .ADDR_WIDTH (32),
    .DATA_WIDTH (32)
  ) u_axil_if (
    .aclk    (aclk),
    .aresetn (aresetn)
  );

  // Simple 16-word (64-byte) AXI4-Lite Slave Register File DUT with byte-strobe & DECERR support
  logic [31:0] slv_mem [0:15];
  logic        aw_seen;
  logic [31:0] aw_addr_q;
  logic        w_seen;
  logic [31:0] w_data_q;
  logic [3:0]  w_strb_q;

  always_ff @(posedge aclk or negedge aresetn) begin
    if (!aresetn) begin
      for (int i = 0; i < 16; i++) slv_mem[i] <= 32'h0;
      u_axil_if.awready <= 1'b0;
      u_axil_if.wready  <= 1'b0;
      u_axil_if.bvalid  <= 1'b0;
      u_axil_if.bresp   <= 2'b00;
      u_axil_if.arready <= 1'b0;
      u_axil_if.rvalid  <= 1'b0;
      u_axil_if.rdata   <= 32'h0;
      u_axil_if.rresp   <= 2'b00;
      aw_seen           <= 1'b0;
      w_seen            <= 1'b0;
    end else begin
      // Write Address handshake
      if (u_axil_if.awvalid && !aw_seen && !u_axil_if.bvalid) begin
        u_axil_if.awready <= 1'b1;
        aw_seen           <= 1'b1;
        aw_addr_q         <= u_axil_if.awaddr;
      end else begin
        u_axil_if.awready <= 1'b0;
      end

      // Write Data handshake
      if (u_axil_if.wvalid && !w_seen && !u_axil_if.bvalid) begin
        u_axil_if.wready <= 1'b1;
        w_seen           <= 1'b1;
        w_data_q         <= u_axil_if.wdata;
        w_strb_q         <= u_axil_if.wstrb;
      end else begin
        u_axil_if.wready <= 1'b0;
      end

      // Commit write when both AW and W have completed
      if ((aw_seen || (u_axil_if.awvalid && u_axil_if.awready)) &&
          (w_seen  || (u_axil_if.wvalid  && u_axil_if.wready))  && !u_axil_if.bvalid) begin
        logic [31:0] eff_addr;
        logic [31:0] eff_data;
        logic [3:0]  eff_strb;
        eff_addr = aw_seen ? aw_addr_q : u_axil_if.awaddr;
        eff_data = w_seen  ? w_data_q  : u_axil_if.wdata;
        eff_strb = w_seen  ? w_strb_q  : u_axil_if.wstrb;

        aw_seen          <= 1'b0;
        w_seen           <= 1'b0;
        u_axil_if.bvalid <= 1'b1;
        if (eff_addr < 32'h0000_0040) begin
          u_axil_if.bresp <= 2'b00; // OKAY
          for (int b = 0; b < 4; b++) begin
            if (eff_strb[b]) slv_mem[eff_addr[5:2]][b*8 +: 8] <= eff_data[b*8 +: 8];
          end
        end else begin
          u_axil_if.bresp <= 2'b11; // DECERR for out-of-range address
        end
      end else if (u_axil_if.bvalid && u_axil_if.bready) begin
        u_axil_if.bvalid <= 1'b0;
      end

      // Read Address & Read Data channel
      if (u_axil_if.arvalid && !u_axil_if.arready && !u_axil_if.rvalid) begin
        u_axil_if.arready <= 1'b1;
        u_axil_if.rvalid  <= 1'b1;
        if (u_axil_if.araddr < 32'h0000_0040) begin
          u_axil_if.rdata <= slv_mem[u_axil_if.araddr[5:2]];
          u_axil_if.rresp <= 2'b00;
        end else begin
          u_axil_if.rdata <= 32'hDEAD_BEEF;
          u_axil_if.rresp <= 2'b11;
        end
      end else begin
        u_axil_if.arready <= 1'b0;
        if (u_axil_if.rvalid && u_axil_if.rready) begin
          u_axil_if.rvalid <= 1'b0;
        end
      end
    end
  end

  initial begin
    run_test();
  end

endmodule
