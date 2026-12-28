`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axi4_pkg::*;
  import axi4_tb_pkg::*;

  logic aclk    = 1'b0;
  logic aresetn = 1'b0;

  always #2.5ns aclk = ~aclk; // 200 MHz

  initial begin
    aresetn = 1'b0;
    repeat (10) @(posedge aclk);
    aresetn = 1'b1;
  end

  axi4_if #(
    .INST_NAME  ("axi4_if"),
    .ADDR_WIDTH (64),
    .DATA_WIDTH (64),
    .ID_WIDTH   (4)
  ) u_axi4_if (
    .aclk    (aclk),
    .aresetn (aresetn)
  );

  initial begin
    run_test();
  end
endmodule

