`ifndef TUNNEL_FRAMER_ENV_SVH
`define TUNNEL_FRAMER_ENV_SVH

class tunnel_framer_env extends uvm_env;
  `uvm_component_utils(tunnel_framer_env)

  axis_agent               eth_tx_agent; // Drives s_axis_eth into DUT
  axis_agent               eth_rx_agent; // Monitors m_axis_eth from DUT
  tunnel_framer_scoreboard scoreboard;

  axis_agent_cfg           tx_cfg;
  axis_agent_cfg           rx_cfg;

  function new(string name = "tunnel_framer_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    tx_cfg = axis_agent_cfg::type_id::create("tx_cfg");
    tx_cfg.mode        = AXIS_MODE_MASTER;
    tx_cfg.has_monitor = 1'b0;
    tx_cfg.inst_name   = "s_axis_eth";

    rx_cfg = axis_agent_cfg::type_id::create("rx_cfg");
    rx_cfg.mode        = AXIS_MODE_SLAVE;
    rx_cfg.has_monitor = 1'b1;
    rx_cfg.inst_name   = "m_axis_eth";

    uvm_config_db#(axis_agent_cfg)::set(this, "eth_tx_agent", "cfg", tx_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "eth_rx_agent", "cfg", rx_cfg);

    eth_tx_agent = axis_agent::type_id::create("eth_tx_agent", this);
    eth_rx_agent = axis_agent::type_id::create("eth_rx_agent", this);
    scoreboard   = tunnel_framer_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    eth_rx_agent.ap.connect(scoreboard.eth_rx_imp);
  endfunction
endclass

`endif
