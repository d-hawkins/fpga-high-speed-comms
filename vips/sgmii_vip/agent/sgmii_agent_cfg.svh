`ifndef SGMII_AGENT_CFG_SVH
`define SGMII_AGENT_CFG_SVH

class sgmii_agent_cfg extends uvm_object;
  `uvm_object_utils(sgmii_agent_cfg)

  sgmii_mode_e   mode        = SGMII_MODE_MASTER;
  bit            has_monitor = 1'b1;
  sgmii_speed_e  speed       = SGMII_SPEED_1000M;
  bit            enable_an   = 1'b1;     // 1: Exchange /C1/C2/ SGMII AN ordered sets; 0: Skip AN, stream /I1/I2/ idles
  logic [15:0]   an_cfg_reg  = 16'h9801; // SGMII PHY->MAC config: Link=1, FD=1, 1000Mbps=2'b10, bit0=1
  string         inst_name   = "sgmii_if";
  sgmii_accessor acc;

  function new(string name = "sgmii_agent_cfg");
    super.new(name);
  endfunction

  // Helper to automatically set speed bits [11:10] in SGMII config_reg
  function void update_an_reg_for_speed();
    an_cfg_reg[15]    = 1'b1; // Link up
    an_cfg_reg[12]    = 1'b1; // Full duplex
    an_cfg_reg[0]     = 1'b1; // SGMII indicator bit
    case (speed)
      SGMII_SPEED_1000M: an_cfg_reg[11:10] = 2'b10;
      SGMII_SPEED_100M:  an_cfg_reg[11:10] = 2'b01;
      SGMII_SPEED_10M:   an_cfg_reg[11:10] = 2'b00;
    endcase
  endfunction
endclass

`endif
