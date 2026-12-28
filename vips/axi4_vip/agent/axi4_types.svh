`ifndef AXI4_TYPES_SVH
`define AXI4_TYPES_SVH

parameter int AXI4_MAX_ADDR_W = 64;
parameter int AXI4_MAX_DATA_W = 256;
parameter int AXI4_MAX_ID_W   = 16;

typedef enum int {
  AXI4_MODE_MASTER  = 0,
  AXI4_MODE_SLAVE   = 1,
  AXI4_MODE_MONITOR = 2
} axi4_mode_e;

typedef enum bit {
  AXI4_READ  = 1'b0,
  AXI4_WRITE = 1'b1
} axi4_op_e;

typedef enum logic [1:0] {
  AXI4_BURST_FIXED = 2'b00,
  AXI4_BURST_INCR  = 2'b01,
  AXI4_BURST_WRAP  = 2'b10
} axi4_burst_e;

typedef enum logic [1:0] {
  AXI4_RESP_OKAY   = 2'b00,
  AXI4_RESP_EXOKAY = 2'b01,
  AXI4_RESP_SLVERR = 2'b10,
  AXI4_RESP_DECERR = 2'b11
} axi4_resp_e;

`endif
