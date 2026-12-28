`ifndef TUNNEL_FRAMER_TB_PKG_SV
`define TUNNEL_FRAMER_TB_PKG_SV

package tunnel_framer_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axis_pkg::*;
  import axis_tunnel_pkg::*;

  `include "tunnel_framer_scoreboard.svh"
  `include "tunnel_framer_env.svh"
  `include "tunnel_framer_sequences.svh"
  `include "tunnel_framer_tests.svh"
endpackage

`endif
