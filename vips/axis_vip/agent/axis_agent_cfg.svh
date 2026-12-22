`ifndef AXIS_AGENT_CFG_SVH
`define AXIS_AGENT_CFG_SVH

class axis_agent_cfg extends uvm_object;
  `uvm_object_utils(axis_agent_cfg)

  axis_mode_e        mode            = AXIS_MODE_MASTER;
  bit                has_monitor     = 1'b1;
  string             inst_name       = "axis_if"; // Matches INST_NAME parameter on axis_if
  axis_idle_mode_e   idle_mode       = AXIS_IDLE_RAND;
  axis_tready_mode_e tready_mode     = AXIS_TREADY_RAND_PER_BEAT;
  int unsigned       tready_high_pct = 50; // Used in AXIS_TREADY_FREE_RUNNING_RAND (0..100)

  // Auto-populated from concrete accessor during agent build_phase
  int                data_width      = 64;
  int                id_width        = 4;
  int                dest_width      = 4;
  int                user_width      = 8;

  axis_accessor      acc;

  function new(string name = "axis_agent_cfg");
    super.new(name);
  endfunction

  function void sync_widths_from_accessor();
    if (acc != null) begin
      data_width = acc.get_data_width();
      id_width   = acc.get_id_width();
      dest_width = acc.get_dest_width();
      user_width = acc.get_user_width();
    end
  endfunction
endclass

`endif
