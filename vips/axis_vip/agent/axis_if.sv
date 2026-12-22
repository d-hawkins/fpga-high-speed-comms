`ifndef AXIS_IF_SV
`define AXIS_IF_SV

interface axis_if #(
  parameter string INST_NAME   = "axis_if",
  parameter int    TDATA_WIDTH = 64,
  parameter int    TID_WIDTH   = 4,
  parameter int    TDEST_WIDTH = 4,
  parameter int    TUSER_WIDTH = 8
) (
  input logic aclk,
  input logic aresetn
);
  import uvm_pkg::*;
  import axis_pkg::*;

  localparam int TKEEP_WIDTH = (TDATA_WIDTH / 8) > 0 ? (TDATA_WIDTH / 8) : 1;

  wire                    tvalid;
  wire                    tready;
  wire  [TDATA_WIDTH-1:0] tdata;
  wire  [TKEEP_WIDTH-1:0] tkeep;
  wire  [TKEEP_WIDTH-1:0] tstrb;
  wire                    tlast;
  wire  [TID_WIDTH-1:0]   tid;
  wire  [TDEST_WIDTH-1:0] tdest;
  wire  [TUSER_WIDTH-1:0] tuser;

  // Internal driver shadow registers (driven to 'z when not actively driving)
  logic                   m_drv_en  = 1'b0;
  logic                   tvalid_r  = 1'b0;
  logic [TDATA_WIDTH-1:0] tdata_r   = '0;
  logic [TKEEP_WIDTH-1:0] tkeep_r   = '0;
  logic [TKEEP_WIDTH-1:0] tstrb_r   = '0;
  logic                   tlast_r   = 1'b0;
  logic [TID_WIDTH-1:0]   tid_r     = '0;
  logic [TDEST_WIDTH-1:0] tdest_r   = '0;
  logic [TUSER_WIDTH-1:0] tuser_r   = '0;

  logic                   s_drv_en  = 1'b0;
  logic                   tready_r  = 1'b0;

  assign tvalid = m_drv_en ? tvalid_r : 1'bz;
  assign tdata  = m_drv_en ? tdata_r  : 'z;
  assign tkeep  = m_drv_en ? tkeep_r  : 'z;
  assign tstrb  = m_drv_en ? tstrb_r  : 'z;
  assign tlast  = m_drv_en ? tlast_r  : 1'bz;
  assign tid    = m_drv_en ? tid_r    : 'z;
  assign tdest  = m_drv_en ? tdest_r  : 'z;
  assign tuser  = m_drv_en ? tuser_r  : 'z;
  assign tready = s_drv_en ? tready_r : 1'bz;

  class axis_concrete_accessor extends axis_accessor;
    function new(string name = "axis_concrete_accessor");
      super.new(name);
    endfunction

    virtual function string get_inst_name();
      return INST_NAME;
    endfunction

    virtual function int get_data_width();
      return TDATA_WIDTH;
    endfunction

    virtual function int get_id_width();
      return TID_WIDTH;
    endfunction

    virtual function int get_dest_width();
      return TDEST_WIDTH;
    endfunction

    virtual function int get_user_width();
      return TUSER_WIDTH;
    endfunction

    local task drive_idle_signals(axis_idle_mode_e idle_mode);
      case (idle_mode)
        AXIS_IDLE_ZERO: begin
          tdata_r <= '0;
          tkeep_r <= '0;
          tstrb_r <= '0;
          tlast_r <= 1'b0;
          tid_r   <= '0;
          tdest_r <= '0;
          tuser_r <= '0;
        end
        AXIS_IDLE_RAND: begin
          for (int i = 0; i < TDATA_WIDTH; i += 32) tdata_r[i +: 32] <= $urandom();
          for (int i = 0; i < TKEEP_WIDTH; i += 32) begin
            tkeep_r[i +: 32] <= $urandom();
            tstrb_r[i +: 32] <= $urandom();
          end
          tlast_r <= $urandom_range(0, 1);
          tid_r   <= $urandom();
          tdest_r <= $urandom();
          for (int i = 0; i < TUSER_WIDTH; i += 32) tuser_r[i +: 32] <= $urandom();
        end
        AXIS_IDLE_HOLD: begin
        end
      endcase
    endtask

    virtual task reset_master();
      m_drv_en <= 1'b1;
      tvalid_r <= 1'b0;
      drive_idle_signals(AXIS_IDLE_ZERO);
      wait (aresetn === 1'b1);
    endtask

    virtual task reset_slave();
      s_drv_en <= 1'b1;
      tready_r <= 1'b0;
      wait (aresetn === 1'b1);
    endtask

    virtual task drive_master_beat(axis_seq_item tr, axis_idle_mode_e idle_mode);
      m_drv_en <= 1'b1;

      if (tr.idle_cycles > 0) begin
        tvalid_r <= 1'b0;
        drive_idle_signals(idle_mode);
        repeat (tr.idle_cycles) begin
          @(posedge aclk);
          if (!aresetn) begin
            tvalid_r <= 1'b0;
            drive_idle_signals(AXIS_IDLE_ZERO);
            wait (aresetn === 1'b1);
          end
        end
        @(posedge aclk);
      end else if (!tvalid) begin
        @(posedge aclk);
      end

      while (!aresetn) begin
        tvalid_r <= 1'b0;
        @(posedge aclk);
      end

      tvalid_r <= 1'b1;
      tdata_r  <= tr.tdata[TDATA_WIDTH-1:0];
      tkeep_r  <= tr.tkeep[TKEEP_WIDTH-1:0];
      tstrb_r  <= tr.tstrb[TKEEP_WIDTH-1:0];
      tlast_r  <= tr.tlast;
      tid_r    <= tr.tid[TID_WIDTH-1:0];
      tdest_r  <= tr.tdest[TDEST_WIDTH-1:0];
      tuser_r  <= tr.tuser[TUSER_WIDTH-1:0];

      do begin
        @(posedge aclk);
      end while (!(aresetn && tvalid && tready));

      if (tr.tlast) begin
        tvalid_r <= 1'b0;
        drive_idle_signals(idle_mode);
      end
    endtask

    virtual task drive_slave_beat(axis_seq_item tr, axis_tready_mode_e rdy_mode, int unsigned rdy_high_pct);
      s_drv_en <= 1'b1;
      case (rdy_mode)
        AXIS_TREADY_ALWAYS_HIGH: begin
          @(posedge aclk);
          while (!aresetn) begin
            tready_r <= 1'b0;
            @(posedge aclk);
          end
          tready_r <= 1'b1;
          do begin
            @(posedge aclk);
          end while (!(aresetn && tvalid && tready));
        end

        AXIS_TREADY_RAND_PER_BEAT: begin
          repeat (tr.idle_cycles) begin
            @(posedge aclk);
            tready_r <= 1'b0;
          end
          @(posedge aclk);
          while (!aresetn) begin
            tready_r <= 1'b0;
            @(posedge aclk);
          end
          tready_r <= 1'b1;
          do begin
            @(posedge aclk);
          end while (!(aresetn && tvalid && tready));
          tready_r <= 1'b0;
        end

        AXIS_TREADY_FREE_RUNNING_RAND: begin
          do begin
            @(posedge aclk);
            if (!aresetn) begin
              tready_r <= 1'b0;
            end else begin
              tready_r <= ($urandom_range(1, 100) <= rdy_high_pct);
            end
          end while (!(aresetn && tvalid && tready));
          tready_r <= 1'b0;
        end
      endcase
    endtask

    virtual task monitor_beat(output axis_seq_item tr);
      do begin
        @(posedge aclk);
      end while (!(aresetn && tvalid && tready));

      tr = axis_seq_item::type_id::create("mon_beat");
      tr.tdata = '0;
      tr.tkeep = '0;
      tr.tstrb = '0;
      tr.tid   = '0;
      tr.tdest = '0;
      tr.tuser = '0;

      tr.tdata[TDATA_WIDTH-1:0] = tdata;
      tr.tkeep[TKEEP_WIDTH-1:0] = tkeep;
      tr.tstrb[TKEEP_WIDTH-1:0] = tstrb;
      tr.tlast                  = tlast;
      tr.tid[TID_WIDTH-1:0]     = tid;
      tr.tdest[TDEST_WIDTH-1:0] = tdest;
      tr.tuser[TUSER_WIDTH-1:0] = tuser;
      tr.idle_cycles            = 0;
    endtask
  endclass

  axis_concrete_accessor acc_inst;
  initial begin
    acc_inst = new($sformatf("%m.acc_inst"));
    uvm_config_db#(axis_accessor)::set(null, "*", INST_NAME, acc_inst);
    uvm_config_db#(axis_accessor)::set(null, "*", "acc", acc_inst);
  end

endinterface

`endif

