`ifndef AXIL_TYPES_SVH
`define AXIL_TYPES_SVH

`ifndef AXIL_MAX_ADDR_W
  `define AXIL_MAX_ADDR_W 64
`endif

`ifndef AXIL_MAX_DATA_W
  `define AXIL_MAX_DATA_W 64
`endif

typedef enum bit {
  AXIL_MODE_MASTER  = 1'b0,
  AXIL_MODE_MONITOR = 1'b1
} axil_mode_e;

typedef enum bit {
  AXIL_READ  = 1'b0,
  AXIL_WRITE = 1'b1
} axil_op_e;

typedef enum logic [1:0] {
  AXIL_RESP_OKAY   = 2'b00,
  AXIL_RESP_EXOKAY = 2'b01,
  AXIL_RESP_SLVERR = 2'b10,
  AXIL_RESP_DECERR = 2'b11
} axil_resp_e;

`endif

