`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import sgmii_pkg::*;
  import sgmii_tb_pkg::*;

  logic clk625_p;
  logic clk625_n;
  logic rst_n;

  // 625 MHz differential reference clock (1.6 ns period -> 800 ps half-period = 1.25 Gbps DDR UI)
  initial begin
    clk625_p = 1'b0;
    forever #800ps clk625_p = ~clk625_p;
  end
  assign clk625_n = ~clk625_p;

  initial begin
    rst_n = 1'b0;
    repeat (10) @(posedge clk625_p);
    rst_n = 1'b1;
  end

  sgmii_if #(
    .INST_NAME("sgmii_loopback_if")
  ) u_sgmii_if (
    .clk625_p(clk625_p),
    .clk625_n(clk625_n),
    .rst_n   (rst_n)
  );

  initial begin
    run_test("sgmii_single_frame_test");
  end

endmodule
