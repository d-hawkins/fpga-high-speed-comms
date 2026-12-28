`ifndef AXI4_IF_SV
`define AXI4_IF_SV

interface axi4_if #(
  parameter string INST_NAME  = "axi4_if",
  parameter int    ADDR_WIDTH = 32,
  parameter int    DATA_WIDTH = 64,
  parameter int    ID_WIDTH   = 4
) (
  input logic aclk,
  input logic aresetn
);
  import uvm_pkg::*;
  import axi4_pkg::*;

  localparam int STRB_WIDTH = (DATA_WIDTH / 8) > 0 ? (DATA_WIDTH / 8) : 1;

  // Write Address Channel
  wire [ID_WIDTH-1:0]   awid;
  wire [ADDR_WIDTH-1:0] awaddr;
  wire [7:0]            awlen;
  wire [2:0]            awsize;
  wire [1:0]            awburst;
  wire [3:0]            awcache;
  wire [2:0]            awprot;
  wire                  awvalid;
  wire                  awready;

  // Write Data Channel
  wire [DATA_WIDTH-1:0] wdata;
  wire [STRB_WIDTH-1:0] wstrb;
  wire                  wlast;
  wire                  wvalid;
  wire                  wready;

  // Write Response Channel
  wire [ID_WIDTH-1:0]   bid;
  wire [1:0]            bresp;
  wire                  bvalid;
  wire                  bready;

  // Read Address Channel
  wire [ID_WIDTH-1:0]   arid;
  wire [ADDR_WIDTH-1:0] araddr;
  wire [7:0]            arlen;
  wire [2:0]            arsize;
  wire [1:0]            arburst;
  wire [3:0]            arcache;
  wire [2:0]            arprot;
  wire                  arvalid;
  wire                  arready;

  // Read Data Channel
  wire [ID_WIDTH-1:0]   rid;
  wire [DATA_WIDTH-1:0] rdata;
  wire [1:0]            rresp;
  wire                  rlast;
  wire                  rvalid;
  wire                  rready;

  // Master-side shadow registers (high-Z when m_drv_en == 0)
  logic                  m_drv_en  = 1'b0;
  logic [ID_WIDTH-1:0]   awid_r    = '0;
  logic [ADDR_WIDTH-1:0] awaddr_r  = '0;
  logic [7:0]            awlen_r   = '0;
  logic [2:0]            awsize_r  = '0;
  logic [1:0]            awburst_r = 2'b01;
  logic [3:0]            awcache_r = 4'b0011;
  logic [2:0]            awprot_r  = 3'b000;
  logic                  awvalid_r = 1'b0;
  logic [DATA_WIDTH-1:0] wdata_r   = '0;
  logic [STRB_WIDTH-1:0] wstrb_r   = '0;
  logic                  wlast_r   = 1'b0;
  logic                  wvalid_r  = 1'b0;
  logic                  bready_r  = 1'b0;
  logic [ID_WIDTH-1:0]   arid_r    = '0;
  logic [ADDR_WIDTH-1:0] araddr_r  = '0;
  logic [7:0]            arlen_r   = '0;
  logic [2:0]            arsize_r  = '0;
  logic [1:0]            arburst_r = 2'b01;
  logic [3:0]            arcache_r = 4'b0011;
  logic [2:0]            arprot_r  = 3'b000;
  logic                  arvalid_r = 1'b0;
  logic                  rready_r  = 1'b0;

  // Slave-side shadow registers (high-Z when s_drv_en == 0)
  logic                  s_drv_en  = 1'b0;
  logic                  awready_r = 1'b0;
  logic                  wready_r  = 1'b0;
  logic [ID_WIDTH-1:0]   bid_r     = '0;
  logic [1:0]            bresp_r   = 2'b00;
  logic                  bvalid_r  = 1'b0;
  logic                  arready_r = 1'b0;
  logic [ID_WIDTH-1:0]   rid_r     = '0;
  logic [DATA_WIDTH-1:0] rdata_r   = '0;
  logic [1:0]            rresp_r   = 2'b00;
  logic                  rlast_r   = 1'b0;
  logic                  rvalid_r  = 1'b0;

  assign awid    = m_drv_en ? awid_r    : 'z;
  assign awaddr  = m_drv_en ? awaddr_r  : 'z;
  assign awlen   = m_drv_en ? awlen_r   : 'z;
  assign awsize  = m_drv_en ? awsize_r  : 'z;
  assign awburst = m_drv_en ? awburst_r : 'z;
  assign awcache = m_drv_en ? awcache_r : 'z;
  assign awprot  = m_drv_en ? awprot_r  : 'z;
  assign awvalid = m_drv_en ? awvalid_r : 1'bz;
  assign wdata   = m_drv_en ? wdata_r   : 'z;
  assign wstrb   = m_drv_en ? wstrb_r   : 'z;
  assign wlast   = m_drv_en ? wlast_r   : 1'bz;
  assign wvalid  = m_drv_en ? wvalid_r  : 1'bz;
  assign bready  = m_drv_en ? bready_r  : 1'bz;
  assign arid    = m_drv_en ? arid_r    : 'z;
  assign araddr  = m_drv_en ? araddr_r  : 'z;
  assign arlen   = m_drv_en ? arlen_r   : 'z;
  assign arsize  = m_drv_en ? arsize_r  : 'z;
  assign arburst = m_drv_en ? arburst_r : 'z;
  assign arcache = m_drv_en ? arcache_r : 'z;
  assign arprot  = m_drv_en ? arprot_r  : 'z;
  assign arvalid = m_drv_en ? arvalid_r : 1'bz;
  assign rready  = m_drv_en ? rready_r  : 1'bz;

  assign awready = s_drv_en ? awready_r : 1'bz;
  assign wready  = s_drv_en ? wready_r  : 1'bz;
  assign bid     = s_drv_en ? bid_r     : 'z;
  assign bresp   = s_drv_en ? bresp_r   : 'z;
  assign bvalid  = s_drv_en ? bvalid_r  : 1'bz;
  assign arready = s_drv_en ? arready_r : 1'bz;
  assign rid     = s_drv_en ? rid_r     : 'z;
  assign rdata   = s_drv_en ? rdata_r   : 'z;
  assign rresp   = s_drv_en ? rresp_r   : 'z;
  assign rlast   = s_drv_en ? rlast_r   : 1'bz;
  assign rvalid  = s_drv_en ? rvalid_r  : 1'bz;

  class axi4_concrete_accessor extends axi4_accessor;
    bit [7:0] mem[logic [AXI4_MAX_ADDR_W-1:0]];

    function new(string name = "axi4_concrete_accessor");
      super.new(name);
    endfunction

    virtual function string get_inst_name(); return INST_NAME; endfunction
    virtual function int get_addr_width();   return ADDR_WIDTH; endfunction
    virtual function int get_data_width();   return DATA_WIDTH; endfunction
    virtual function int get_id_width();     return ID_WIDTH; endfunction

    virtual function void write_mem_byte(logic [AXI4_MAX_ADDR_W-1:0] addr, byte val);
      mem[addr] = val;
    endfunction

    virtual function byte read_mem_byte(logic [AXI4_MAX_ADDR_W-1:0] addr);
      if (mem.exists(addr)) return mem[addr];
      return 8'h00;
    endfunction

    virtual function bit mem_exists(logic [AXI4_MAX_ADDR_W-1:0] addr);
      return mem.exists(addr);
    endfunction

    virtual function void clear_mem();
      mem.delete();
    endfunction

    function logic [AXI4_MAX_ADDR_W-1:0] calc_beat_addr(
      logic [AXI4_MAX_ADDR_W-1:0] start_addr,
      int                         beat_idx,
      logic [7:0]                 burst_len,
      logic [2:0]                 burst_size,
      axi4_burst_e                burst_type
    );
      int unsigned num_bytes;
      int unsigned wrap_size;
      logic [AXI4_MAX_ADDR_W-1:0] aligned_addr;
      logic [AXI4_MAX_ADDR_W-1:0] wrap_base;
      logic [AXI4_MAX_ADDR_W-1:0] offset;

      num_bytes    = (1 << burst_size);
      aligned_addr = (start_addr / num_bytes) * num_bytes;

      case (burst_type)
        AXI4_BURST_FIXED: return start_addr;
        AXI4_BURST_WRAP: begin
          wrap_size = num_bytes * (int'(burst_len) + 1);
          wrap_base = (aligned_addr / wrap_size) * wrap_size;
          offset    = ((aligned_addr - wrap_base) + (beat_idx * num_bytes)) % wrap_size;
          return wrap_base + offset;
        end
        default: begin
          if (beat_idx == 0) return start_addr;
          return aligned_addr + (beat_idx * num_bytes);
        end
      endcase
    endfunction

    virtual task reset_master();
      m_drv_en  <= 1'b1;
      awid_r    <= '0;
      awaddr_r  <= '0;
      awlen_r   <= '0;
      awsize_r  <= '0;
      awburst_r <= AXI4_BURST_INCR;
      awcache_r <= 4'b0011;
      awprot_r  <= 3'b000;
      awvalid_r <= 1'b0;
      wdata_r   <= '0;
      wstrb_r   <= '0;
      wlast_r   <= 1'b0;
      wvalid_r  <= 1'b0;
      bready_r  <= 1'b0;
      arid_r    <= '0;
      araddr_r  <= '0;
      arlen_r   <= '0;
      arsize_r  <= '0;
      arburst_r <= AXI4_BURST_INCR;
      arcache_r <= 4'b0011;
      arprot_r  <= 3'b000;
      arvalid_r <= 1'b0;
      rready_r  <= 1'b0;
      wait (aresetn === 1'b1);
    endtask

    virtual task reset_slave();
      s_drv_en  <= 1'b1;
      awready_r <= 1'b0;
      wready_r  <= 1'b0;
      bid_r     <= '0;
      bresp_r   <= AXI4_RESP_OKAY;
      bvalid_r  <= 1'b0;
      arready_r <= 1'b0;
      rid_r     <= '0;
      rdata_r   <= '0;
      rresp_r   <= AXI4_RESP_OKAY;
      rlast_r   <= 1'b0;
      rvalid_r  <= 1'b0;
      wait (aresetn === 1'b1);
    endtask

    virtual task drive_txn(axi4_seq_item tr);
      int num_beats;
      m_drv_en  <= 1'b1;
      num_beats = int'(tr.len) + 1;

      if (tr.op == AXI4_WRITE) begin
        tr.bresp = AXI4_RESP_OKAY;
        fork
          begin
            repeat (tr.addr_delay) @(posedge aclk);
            @(posedge aclk);
            awid_r    <= tr.id[ID_WIDTH-1:0];
            awaddr_r  <= tr.addr[ADDR_WIDTH-1:0];
            awlen_r   <= tr.len;
            awsize_r  <= tr.size;
            awburst_r <= tr.burst;
            awcache_r <= tr.cache;
            awprot_r  <= tr.prot;
            awvalid_r <= 1'b1;
            do @(posedge aclk); while (!(aresetn && awvalid && awready));
            awvalid_r <= 1'b0;
          end
          begin
            @(posedge aclk);
            for (int i = 0; i < num_beats; i++) begin
              if (tr.beat_delay > 0) begin
                wvalid_r <= 1'b0;
                wlast_r  <= 1'b0;
                repeat (tr.beat_delay) @(posedge aclk);
              end
              wdata_r  <= (i < tr.data.size())  ? tr.data[i][DATA_WIDTH-1:0]  : '0;
              wstrb_r  <= (i < tr.wstrb.size()) ? tr.wstrb[i][STRB_WIDTH-1:0] : '1;
              wlast_r  <= (i == num_beats - 1);
              wvalid_r <= 1'b1;
              do @(posedge aclk); while (!(aresetn && wvalid && wready));
            end
            wvalid_r <= 1'b0;
            wlast_r  <= 1'b0;
          end
        join

        repeat (tr.resp_delay) @(posedge aclk);
        @(posedge aclk);
        bready_r <= 1'b1;
        do @(posedge aclk); while (!(aresetn && bvalid && bready));
        tr.bresp = axi4_resp_e'(bresp);
        bready_r <= 1'b0;
      end else begin
        tr.allocate_beats(num_beats);
        repeat (tr.addr_delay) @(posedge aclk);
        @(posedge aclk);
        arid_r    <= tr.id[ID_WIDTH-1:0];
        araddr_r  <= tr.addr[ADDR_WIDTH-1:0];
        arlen_r   <= tr.len;
        arsize_r  <= tr.size;
        arburst_r <= tr.burst;
        arcache_r <= tr.cache;
        arprot_r  <= tr.prot;
        arvalid_r <= 1'b1;
        do @(posedge aclk); while (!(aresetn && arvalid && arready));
        arvalid_r <= 1'b0;

        @(posedge aclk);
        for (int i = 0; i < num_beats; i++) begin
          if (tr.resp_delay > 0) begin
            rready_r <= 1'b0;
            repeat (tr.resp_delay) @(posedge aclk);
          end
          rready_r <= 1'b1;
          do @(posedge aclk); while (!(aresetn && rvalid && rready));
          tr.data[i]  = '0;
          tr.data[i][DATA_WIDTH-1:0] = rdata;
          tr.rresp[i] = axi4_resp_e'(rresp);
        end
        rready_r <= 1'b0;
      end
    endtask

    virtual task run_slave(
      bit                         err_en    = 1'b0,
      logic [AXI4_MAX_ADDR_W-1:0] err_base  = '0,
      logic [AXI4_MAX_ADDR_W-1:0] err_mask  = '0,
      axi4_resp_e                 err_resp  = AXI4_RESP_SLVERR,
      int unsigned                resp_lat  = 1
    );
      s_drv_en <= 1'b1;
      fork
        forever begin
          logic [ID_WIDTH-1:0]        cur_id;
          logic [AXI4_MAX_ADDR_W-1:0] cur_addr;
          logic [7:0]                 cur_len;
          logic [2:0]                 cur_size;
          axi4_burst_e                cur_burst;
          int                         beats;
          bit                         is_err;

          @(posedge aclk);
          if (!aresetn) begin
            awready_r <= 1'b0;
            wready_r  <= 1'b0;
            bvalid_r  <= 1'b0;
            continue;
          end

          awready_r <= 1'b1;
          @(posedge aclk);
          while (!(aresetn && awvalid && awready)) @(posedge aclk);
          cur_id    = awid;
          cur_addr  = '0;
          cur_addr[ADDR_WIDTH-1:0] = awaddr;
          cur_len   = awlen;
          cur_size  = awsize;
          cur_burst = axi4_burst_e'(awburst);
          awready_r <= 1'b0;

          beats  = int'(cur_len) + 1;
          is_err = err_en && (((cur_addr ^ err_base) & err_mask) == '0);

          wready_r <= 1'b1;
          for (int i = 0; i < beats; i++) begin
            logic [AXI4_MAX_ADDR_W-1:0] beat_addr;
            int unsigned lane_off;
            @(posedge aclk);
            while (!(aresetn && wvalid && wready)) @(posedge aclk);
            if (!is_err) begin
              beat_addr = calc_beat_addr(cur_addr, i, cur_len, cur_size, cur_burst);
              lane_off  = beat_addr % STRB_WIDTH;
              for (int b = 0; b < (1 << cur_size); b++) begin
                int lane = (lane_off + b) % STRB_WIDTH;
                if (wstrb[lane]) begin
                  mem[beat_addr + b] = wdata[(lane*8) +: 8];
                end
              end
            end
          end
          wready_r <= 1'b0;

          repeat (resp_lat) @(posedge aclk);
          bid_r    <= cur_id;
          bresp_r  <= is_err ? err_resp : AXI4_RESP_OKAY;
          bvalid_r <= 1'b1;
          do @(posedge aclk); while (!(aresetn && bvalid && bready));
          bvalid_r <= 1'b0;
        end

        forever begin
          logic [ID_WIDTH-1:0]        cur_id;
          logic [AXI4_MAX_ADDR_W-1:0] cur_addr;
          logic [7:0]                 cur_len;
          logic [2:0]                 cur_size;
          axi4_burst_e                cur_burst;
          int                         beats;
          bit                         is_err;

          @(posedge aclk);
          if (!aresetn) begin
            arready_r <= 1'b0;
            rvalid_r  <= 1'b0;
            rlast_r   <= 1'b0;
            continue;
          end

          arready_r <= 1'b1;
          @(posedge aclk);
          while (!(aresetn && arvalid && arready)) @(posedge aclk);
          cur_id    = arid;
          cur_addr  = '0;
          cur_addr[ADDR_WIDTH-1:0] = araddr;
          cur_len   = arlen;
          cur_size  = arsize;
          cur_burst = axi4_burst_e'(arburst);
          arready_r <= 1'b0;

          beats  = int'(cur_len) + 1;
          is_err = err_en && (((cur_addr ^ err_base) & err_mask) == '0);

          repeat (resp_lat) @(posedge aclk);
          for (int i = 0; i < beats; i++) begin
            logic [AXI4_MAX_ADDR_W-1:0] beat_addr;
            logic [DATA_WIDTH-1:0]      rd_word;
            int unsigned                lane_off;

            beat_addr = calc_beat_addr(cur_addr, i, cur_len, cur_size, cur_burst);
            lane_off  = beat_addr % STRB_WIDTH;
            rd_word   = '0;
            if (!is_err) begin
              for (int b = 0; b < (1 << cur_size); b++) begin
                int lane = (lane_off + b) % STRB_WIDTH;
                rd_word[(lane*8) +: 8] = read_mem_byte(beat_addr + b);
              end
            end

            rid_r    <= cur_id;
            rdata_r  <= rd_word;
            rresp_r  <= is_err ? err_resp : AXI4_RESP_OKAY;
            rlast_r  <= (i == beats - 1);
            rvalid_r <= 1'b1;
            do @(posedge aclk); while (!(aresetn && rvalid && rready));
          end
          rvalid_r <= 1'b0;
          rlast_r  <= 1'b0;
        end
      join_none
      wait (1'b0);
    endtask

    virtual task monitor_txn(output axi4_seq_item tr);
      axi4_seq_item wr_item;
      axi4_seq_item rd_item;
      logic [AXI4_MAX_DATA_W-1:0]     wdata_q[$];
      logic [(AXI4_MAX_DATA_W/8)-1:0] wstrb_q[$];
      logic [AXI4_MAX_DATA_W-1:0]     rdata_q[$];
      axi4_resp_e                     rresp_q[$];
      bit done = 1'b0;

      while (!done) begin
        @(posedge aclk);
        if (!aresetn) continue;

        if (awvalid && awready) begin
          wr_item = axi4_seq_item::type_id::create("mon_wr");
          wr_item.op    = AXI4_WRITE;
          wr_item.id    = '0;
          wr_item.id[ID_WIDTH-1:0] = awid;
          wr_item.addr  = '0;
          wr_item.addr[ADDR_WIDTH-1:0] = awaddr;
          wr_item.len   = awlen;
          wr_item.size  = awsize;
          wr_item.burst = axi4_burst_e'(awburst);
          wr_item.cache = awcache;
          wr_item.prot  = awprot;
        end

        if (wvalid && wready) begin
          logic [AXI4_MAX_DATA_W-1:0]     d_ext = '0;
          logic [(AXI4_MAX_DATA_W/8)-1:0] s_ext = '0;
          d_ext[DATA_WIDTH-1:0] = wdata;
          s_ext[STRB_WIDTH-1:0] = wstrb;
          wdata_q.push_back(d_ext);
          wstrb_q.push_back(s_ext);
        end

        if (bvalid && bready && wr_item != null) begin
          int n = wdata_q.size();
          wr_item.allocate_beats(n);
          for (int i = 0; i < n; i++) begin
            wr_item.data[i]  = wdata_q[i];
            wr_item.wstrb[i] = wstrb_q[i];
          end
          wr_item.bresp = axi4_resp_e'(bresp);
          wdata_q.delete();
          wstrb_q.delete();
          tr   = wr_item;
          done = 1'b1;
        end else if (arvalid && arready) begin
          rd_item = axi4_seq_item::type_id::create("mon_rd");
          rd_item.op    = AXI4_READ;
          rd_item.id    = '0;
          rd_item.id[ID_WIDTH-1:0] = arid;
          rd_item.addr  = '0;
          rd_item.addr[ADDR_WIDTH-1:0] = araddr;
          rd_item.len   = arlen;
          rd_item.size  = arsize;
          rd_item.burst = axi4_burst_e'(arburst);
          rd_item.cache = arcache;
          rd_item.prot  = arprot;
          rdata_q.delete();
          rresp_q.delete();
        end else if (rvalid && rready && rd_item != null) begin
          logic [AXI4_MAX_DATA_W-1:0] d_ext = '0;
          d_ext[DATA_WIDTH-1:0] = rdata;
          rdata_q.push_back(d_ext);
          rresp_q.push_back(axi4_resp_e'(rresp));
          if (rlast) begin
            int n = rdata_q.size();
            rd_item.allocate_beats(n);
            for (int i = 0; i < n; i++) begin
              rd_item.data[i]  = rdata_q[i];
              rd_item.rresp[i] = rresp_q[i];
            end
            rdata_q.delete();
            rresp_q.delete();
            tr   = rd_item;
            done = 1'b1;
          end
        end
      end
    endtask
  endclass

  axi4_concrete_accessor acc_inst;
  initial begin
    acc_inst = new($sformatf("%m.acc_inst"));
    uvm_config_db#(axi4_accessor)::set(null, "*", INST_NAME, acc_inst);
    uvm_config_db#(axi4_accessor)::set(null, "*", "acc", acc_inst);
  end

endinterface

`endif

