`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  import mdio_pkg::*;
  import mdio_tb_pkg::*;

  logic rst_n;

  // Instantiate MDIO interface
  mdio_if #(.MDC_HALF_PERIOD(20ns)) u_mdio_if (.rst_n(rst_n));

  // Weak pull-up on MDIO line per IEEE 802.3 specification
  pullup(u_mdio_if.mdio);

  initial begin
    rst_n = 1'b0;
    #100ns;
    rst_n = 1'b1;
  end

  initial begin
    // Available +UVM_TESTNAME options:
    //   mdio_c22_single_test (Default: single deterministic C22 write + read)
    //   mdio_c45_single_test (Single deterministic C45 address+write + address+read)
    //   mdio_c22_rand_test   (10 random C22 writes + readbacks)
    //   mdio_c45_rand_test   (10 random C45 writes + readbacks)
    run_test("mdio_c22_single_test");
  end
endmodule
