`ifndef AXIS_ENV_SVH
`define AXIS_ENV_SVH

class axis_env extends uvm_env;
  `uvm_component_utils(axis_env)

  axis_agent      master_agent;
  axis_agent      slave_agent;
  axis_scoreboard scoreboard;

  axis_agent_cfg  mst_cfg;
  axis_agent_cfg  slv_cfg;

  function new(string name = "axis_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "mst_cfg", mst_cfg)) begin
      mst_cfg = axis_agent_cfg::type_id::create("mst_cfg");
      mst_cfg.mode      = AXIS_MODE_MASTER;
      mst_cfg.idle_mode = AXIS_IDLE_RAND;
    end

    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "slv_cfg", slv_cfg)) begin
      slv_cfg = axis_agent_cfg::type_id::create("slv_cfg");
      slv_cfg.mode        = AXIS_MODE_SLAVE;
      slv_cfg.tready_mode = AXIS_TREADY_RAND_PER_BEAT;
    end

    uvm_config_db#(axis_agent_cfg)::set(this, "master_agent", "cfg", mst_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "slave_agent",  "cfg", slv_cfg);

    master_agent = axis_agent::type_id::create("master_agent", this);
    slave_agent  = axis_agent::type_id::create("slave_agent",  this);
    scoreboard   = axis_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // Master driver broadcasts expected beats; Slave monitor samples actual bus handshakes
    master_agent.drv_ap.connect(scoreboard.exp_export);
    slave_agent.ap.connect(scoreboard.act_export);

    // Sync auto-detected bus widths from the concrete accessor to the scoreboard
    scoreboard.data_width = mst_cfg.data_width;
    scoreboard.id_width   = mst_cfg.id_width;
    scoreboard.dest_width = mst_cfg.dest_width;
    scoreboard.user_width = mst_cfg.user_width;
  endfunction
endclass

`endif
