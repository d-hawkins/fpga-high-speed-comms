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
  logic [ID_WIDTH-1:0]   awid;
  logic [ADDR_WIDTH-1:0] awaddr;
  logic [7:0]            awlen;
  logic [2:0]            awsize;
  logic [1:0]            awburst;
  logic [3:0]            awcache;
  logic [2:0]            awprot;
  logic                  awvalid;
  logic                  awready;

  // Write Data Channel
  logic [DATA_WIDTH-1:0] wdata;
  logic [STRB_WIDTH-1:0] wstrb;
  logic                  wlast;
  logic                  wvalid;
  logic                  wready;

  // Write Response Channel
  logic [ID_WIDTH-1:0]   bid;
  logic [1:0]            bresp;
  logic                  bvalid;
  logic                  bready;

  // Read Address Channel
  logic [ID_WIDTH-1:0]   arid;
  logic [ADDR_WIDTH-1:0] araddr;
  logic [7:0]            arlen;
  logic [2:0]            arsize;
  logic [1:0]            arburst;
  logic [3:0]            arcache;
  logic [2:0]            arprot;
  logic                  arvalid;
  logic                  arready;

  // Read Data Channel
  logic [ID_WIDTH-1:0]   rid;
  logic [DATA_WIDTH-1:0] rdata;
  logic [1:0]            rresp;
  logic                  rlast;
  logic                  rvalid;
  logic                  rready;

  class axi4_concrete_accessor extends axi4_accessor;
    // Sparse byte-addressable associative memory array (multi-region 64-bit address space)
    bit [7:0] mem[logic [AXI4_MAX_ADDR_W-1:0]];

    function new(string name = "axi4_concrete_accessor");
      super.new(name);
    endfunction

    virtual function string get_inst_name();
      return INST_NAME;
    endfunction

    virtual function int get_addr_width();
      return ADDR_WIDTH;
    endfunction

    virtual function int get_data_width();
      return DATA_WIDTH;
    endfunction

    virtual function int get_id_width();
      return ID_WIDTH;
    endfunction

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

    // Compute beat byte address for AXI4 FIXED, INCR, and WRAP bursts
    function logic [AXI4_MAX_ADDR_W-1:0] calc_beat_addr(
      logic [AXI4_MAX_ADDR_W-1:0] start_addr,
      int                          beat_idx,
      logic [7:0]                  burst_len,
      logic [2:0]                  burst_size,
      axi4_burst_e                 burst_type
    );
      int unsigned num_bytes;
      int unsigned wrap_size;
      logic [AXI4_MAX_ADDR_W-1:0] aligned_addr;
      logic [AXI4_MAX_ADDR_W-1:0] wrap_base;
      logic [AXI4_MAX_ADDR_W-1:0] offset;

      num_bytes    = (1 << burst_size);
      aligned_addr = (start_addr / num_bytes) * num_bytes;

      case (burst_type)
        AXI4_BURST_FIXED: begin
          return start_addr;
        end
        AXI4_BURST_WRAP: begin
          wrap_size = num_bytes * (int'(burst_len) + 1);
          wrap_base = (aligned_addr / wrap_size) * wrap_size;
          offset    = ((aligned_addr - wrap_base) + (beat_idx * num_bytes)) % wrap_size;
          return wrap_base + offset;
        end
        default: begin // AXI4_BURST_INCR
          if (beat_idx == 0) return start_addr;
          return aligned_addr + (beat_idx * num_bytes);
        end
      endcase
    endfunction

    virtual task reset_master();
      awid    <= '0;
      awaddr  <= '0;
      awlen   <= '0;
      awsize  <= '0;
      awburst <= AXI4_BURST_INCR;
      awcache <= 4'b0011;
      awprot  <= 3'b000;
      awvalid <= 1'b0;
      wdata   <= '0;
      wstrb   <= '0;
      wlast   <= 1'b0;
      wvalid  <= 1'b0;
      bready  <= 1'b0;
      arid    <= '0;
      araddr  <= '0;
      arlen   <= '0;
      arsize  <= '0;
      arburst <= AXI4_BURST_INCR;
      arcache <= 4'b0011;
      arprot  <= 3'b000;
      arvalid <= 1'b0;
      rready  <= 1'b0;
      wait (aresetn === 1'b1);
    endtask

    virtual task reset_slave();
      awready <= 1'b0;
      wready  <= 1'b0;
      bid     <= '0;
      bresp   <= AXI4_RESP_OKAY;
      bvalid  <= 1'b0;
      arready <= 1'b0;
      rid     <= '0;
      rdata   <= '0;
      rresp   <= AXI4_RESP_OKAY;
      rlast   <= 1'b0;
      rvalid  <= 1'b0;
      wait (aresetn === 1'b1);
    endtask

    // Master-mode burst transaction driver
    virtual task drive_txn(axi4_seq_item tr);
      int num_beats;
      num_beats = int'(tr.len) + 1;

      if (tr.op == AXI4_WRITE) begin
        tr.bresp = AXI4_RESP_OKAY;
        fork
          begin
            repeat (tr.addr_delay) @(posedge aclk);
            @(posedge aclk);
            awid    <= tr.id[ID_WIDTH-1:0];
            awaddr  <= tr.addr[ADDR_WIDTH-1:0];
            awlen   <= tr.len;
            awsize  <= tr.size;
            awburst <= tr.burst;
            awcache <= tr.cache;
            awprot  <= tr.prot;
            awvalid <= 1'b1;
            do @(posedge aclk); while (!(aresetn && awvalid && awready));
            awvalid <= 1'b0;
          end
          begin
            @(posedge aclk);
            for (int i = 0; i < num_beats; i++) begin
              if (tr.beat_delay > 0) begin
                wvalid <= 1'b0;
                wlast  <= 1'b0;
                repeat (tr.beat_delay) @(posedge aclk);
              end
              wdata  <= (i < tr.data.size())  ? tr.data[i][DATA_WIDTH-1:0]  : '0;
              wstrb  <= (i < tr.wstrb.size()) ? tr.wstrb[i][STRB_WIDTH-1:0] : '1;
              wlast  <= (i == num_beats - 1);
              wvalid <= 1'b1;
              do @(posedge aclk); while (!(aresetn && wvalid && wready));
            end
            wvalid <= 1'b0;
            wlast  <= 1'b0;
          end
        join

        repeat (tr.resp_delay) @(posedge aclk);
        @(posedge aclk);
        bready <= 1'b1;
        do @(posedge aclk); while (!(aresetn && bvalid && bready));
        tr.bresp = axi4_resp_e'(bresp);
        bready <= 1'b0;
      end else begin
        tr.allocate_beats(num_beats);
        repeat (tr.addr_delay) @(posedge aclk);
        @(posedge aclk);
        arid    <= tr.id[ID_WIDTH-1:0];
        araddr  <= tr.addr[ADDR_WIDTH-1:0];
        arlen   <= tr.len;
        arsize  <= tr.size;
        arburst <= tr.burst;
        arcache <= tr.cache;
        arprot  <= tr.prot;
        arvalid <= 1'b1;
        do @(posedge aclk); while (!(aresetn && arvalid && arready));
        arvalid <= 1'b0;

        @(posedge aclk);
        for (int i = 0; i < num_beats; i++) begin
          if (tr.resp_delay > 0) begin
            rready <= 1'b0;
            repeat (tr.resp_delay) @(posedge aclk);
          end
          rready <= 1'b1;
          do @(posedge aclk); while (!(aresetn && rvalid && rready));
          tr.data[i]  = '0;
          tr.data[i][DATA_WIDTH-1:0] = rdata;
          tr.rresp[i] = axi4_resp_e'(rresp);
        end
        rready <= 1'b0;
      end
    endtask

    // Reactive Slave responder with associative sparse memory & configurable error injection
    virtual task run_slave(
      bit                         err_en    = 1'b0,
      logic [AXI4_MAX_ADDR_W-1:0] err_base  = '0,
      logic [AXI4_MAX_ADDR_W-1:0] err_mask  = '0,
      axi4_resp_e                 err_resp  = AXI4_RESP_SLVERR,
      int unsigned                resp_lat  = 1
    );
      fork
        // Write channel handler (AW -> W -> B)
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
            awready <= 1'b0;
            wready  <= 1'b0;
            bvalid  <= 1'b0;
            continue;
          end

          awready <= 1'b1;
          @(posedge aclk);
          while (!(aresetn && awvalid && awready)) @(posedge aclk);
          cur_id    = awid;
          cur_addr  = '0;
          cur_addr[ADDR_WIDTH-1:0] = awaddr;
          cur_len   = awlen;
          cur_size  = awsize;
          cur_burst = axi4_burst_e'(awburst);
          awready  <= 1'b0;

          beats  = int'(cur_len) + 1;
          is_err = err_en && (((cur_addr ^ err_base) & err_mask) == '0);

          wready <= 1'b1;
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
          wready <= 1'b0;

          repeat (resp_lat) @(posedge aclk);
          bid    <= cur_id;
          bresp  <= is_err ? err_resp : AXI4_RESP_OKAY;
          bvalid <= 1'b1;
          do @(posedge aclk); while (!(aresetn && bvalid && bready));
          bvalid <= 1'b0;
        end

        // Read channel handler (AR -> R)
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
            arready <= 1'b0;
            rvalid  <= 1'b0;
            rlast   <= 1'b0;
            continue;
          end

          arready <= 1'b1;
          @(posedge aclk);
          while (!(aresetn && arvalid && arready)) @(posedge aclk);
          cur_id    = arid;
          cur_addr  = '0;
          cur_addr[ADDR_WIDTH-1:0] = araddr;
          cur_len   = arlen;
          cur_size  = arsize;
          cur_burst = axi4_burst_e'(arburst);
          arready  <= 1'b0;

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

            rid    <= cur_id;
            rdata  <= rd_word;
            rresp  <= is_err ? err_resp : AXI4_RESP_OKAY;
            rlast  <= (i == beats - 1);
            rvalid <= 1'b1;
            do @(posedge aclk); while (!(aresetn && rvalid && rready));
          end
          rvalid <= 1'b0;
          rlast  <= 1'b0;
        end
      join_none
      wait (1'b0);
    endtask

    // Passive bus monitor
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
