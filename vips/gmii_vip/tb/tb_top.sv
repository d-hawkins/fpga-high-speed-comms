`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import gmii_pkg::*;
  import gmii_tb_pkg::*;

  logic clk;
  logic rst_n;

  // 125 MHz GMII clock (8 ns period)
  initial begin
    clk = 1'b0;
    forever #4ns clk = ~clk;
  end

  initial begin
    rst_n = 1'b0;
    repeat (5) @(posedge clk);
    rst_n = 1'b1;
  end

  gmii_if #(
    .INST_NAME("gmii_loopback_if")
  ) u_gmii_if (
    .clk   (clk),
    .clk_en(1'b1),
    .rst_n (rst_n)
  );

  initial begin
    run_test("gmii_single_frame_test");
  end

endmodule
