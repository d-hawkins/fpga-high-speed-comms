`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axis_pkg::*;
  import axis_tb_pkg::*;

  logic aclk;
  logic aresetn;

  // 100 MHz clock generation
  initial begin
    aclk = 1'b0;
    forever #5ns aclk = ~aclk;
  end

  // Active-low reset pulse
  initial begin
    aresetn = 1'b0;
    repeat (5) @(posedge aclk);
    aresetn = 1'b1;
  end

  // Parameterized AXI4-Stream interface instance (unparameterized UVM agent adapts automatically)
  axis_if #(
    .TDATA_WIDTH(64),
    .TID_WIDTH  (4),
    .TDEST_WIDTH(4),
    .TUSER_WIDTH(8)
  ) u_axis_if (
    .aclk   (aclk),
    .aresetn(aresetn)
  );

  initial begin
    run_test("axis_single_pkt_test");
  end

endmodule
