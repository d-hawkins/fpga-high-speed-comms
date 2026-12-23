// ----------------------------------------------------------------------------
// axil_mdio_env.svh
//
// UVM Environment integrating axil_agent (Master), mdio_agent (Slave),
// sideband accessor, and scoreboard.
// ----------------------------------------------------------------------------

`ifndef AXIL_MDIO_ENV_SVH
`define AXIL_MDIO_ENV_SVH

class axil_mdio_env extends uvm_env;
  `uvm_component_utils(axil_mdio_env)

  axil_agent            axil_agt;
  mdio_agent            mdio_agt;
  axil_mdio_scoreboard  sb;

  axil_agent_cfg        axil_cfg;
  mdio_agent_cfg        mdio_cfg;
  axil_mdio_sb_accessor sb_acc;

  function new(string name = "axil_mdio_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Configure AXI4-Lite Master Agent
    axil_cfg             = axil_agent_cfg::type_id::create("axil_cfg");
    axil_cfg.mode        = AXIL_MODE_MASTER;
    axil_cfg.has_monitor = 1'b1;
    axil_cfg.inst_name   = "axil_mst_if";
    uvm_config_db#(axil_agent_cfg)::set(this, "axil_agt", "cfg", axil_cfg);

    // Configure MDIO Slave Agent (emulates Marvell M88E1111 PHY)
    mdio_cfg             = mdio_agent_cfg::type_id::create("mdio_cfg");
    mdio_cfg.mode        = MDIO_MODE_SLAVE;
    mdio_cfg.has_monitor = 1'b1;
    mdio_cfg.inst_name   = "mdio_slv_if";
    uvm_config_db#(mdio_agent_cfg)::set(this, "mdio_agt", "cfg", mdio_cfg);

    // Retrieve Sideband Accessor
    if (!uvm_config_db#(axil_mdio_sb_accessor)::get(this, "", "mdio_sb_if", sb_acc)) begin
      if (!uvm_config_db#(axil_mdio_sb_accessor)::get(this, "", "sb_acc", sb_acc)) begin
        `uvm_fatal("SB_ACC_ERR", "Failed to retrieve axil_mdio_sb_accessor from uvm_config_db")
      end
    end

    axil_agt = axil_agent::type_id::create("axil_agt", this);
    mdio_agt = mdio_agent::type_id::create("mdio_agt", this);
    sb       = axil_mdio_scoreboard::type_id::create("sb", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    axil_agt.ap.connect(sb.axil_imp);
    mdio_agt.ap.connect(sb.mdio_imp);
  endfunction

endclass

`endif
