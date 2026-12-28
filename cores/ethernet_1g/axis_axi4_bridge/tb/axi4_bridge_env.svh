`ifndef AXI4_BRIDGE_ENV_SVH
`define AXI4_BRIDGE_ENV_SVH

class axi4_bridge_env extends uvm_env;
  `uvm_component_utils(axi4_bridge_env)

  axis_agent             eth_tx_agent; // Drives s_axis_eth into bridge
  axis_agent             eth_rx_agent; // Monitors m_axis_eth from bridge
  axi4_agent             m_axi_slv_agent; // Reactive sparse memory on m_axi_*
  axi4_agent             s_axi_mst_agent; // Burst master driving s_axi_*
  axi4_bridge_scoreboard scoreboard;

  axis_agent_cfg         eth_tx_cfg;
  axis_agent_cfg         eth_rx_cfg;
  axi4_agent_cfg         m_axi_cfg;
  axi4_agent_cfg         s_axi_cfg;

  function new(string name = "axi4_bridge_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    eth_tx_cfg = axis_agent_cfg::type_id::create("eth_tx_cfg");
    eth_tx_cfg.mode        = AXIS_MODE_MASTER;
    eth_tx_cfg.has_monitor = 1'b0;
    eth_tx_cfg.inst_name   = "s_axis_eth";

    eth_rx_cfg = axis_agent_cfg::type_id::create("eth_rx_cfg");
    eth_rx_cfg.mode        = AXIS_MODE_SLAVE;
    eth_rx_cfg.has_monitor = 1'b1;
    eth_rx_cfg.inst_name   = "m_axis_eth";

    // m_axi_* reactive sparse memory + SLVERR injection window at 0x8000_F000..0x8000_FFFF
    m_axi_cfg = axi4_agent_cfg::type_id::create("m_axi_cfg");
    m_axi_cfg.mode           = AXI4_MODE_SLAVE;
    m_axi_cfg.has_monitor    = 1'b0;
    m_axi_cfg.inst_name      = "m_axi_if";
    m_axi_cfg.slave_err_en   = 1'b1;
    m_axi_cfg.slave_err_base = 64'h0000_0000_8000_F000;
    m_axi_cfg.slave_err_mask = 64'hFFFF_FFFF_FFFF_F000;
    m_axi_cfg.slave_err_resp = AXI4_RESP_SLVERR;

    // s_axi_* burst master
    s_axi_cfg = axi4_agent_cfg::type_id::create("s_axi_cfg");
    s_axi_cfg.mode        = AXI4_MODE_MASTER;
    s_axi_cfg.has_monitor = 1'b0;
    s_axi_cfg.inst_name   = "s_axi_if";

    uvm_config_db#(axis_agent_cfg)::set(this, "eth_tx_agent",    "cfg", eth_tx_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "eth_rx_agent",    "cfg", eth_rx_cfg);
    uvm_config_db#(axi4_agent_cfg)::set(this, "m_axi_slv_agent", "cfg", m_axi_cfg);
    uvm_config_db#(axi4_agent_cfg)::set(this, "s_axi_mst_agent", "cfg", s_axi_cfg);

    eth_tx_agent    = axis_agent::type_id::create("eth_tx_agent", this);
    eth_rx_agent    = axis_agent::type_id::create("eth_rx_agent", this);
    m_axi_slv_agent = axi4_agent::type_id::create("m_axi_slv_agent", this);
    s_axi_mst_agent = axi4_agent::type_id::create("s_axi_mst_agent", this);
    scoreboard      = axi4_bridge_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    eth_rx_agent.ap.connect(scoreboard.eth_rx_imp);
  endfunction
endclass

`endif
