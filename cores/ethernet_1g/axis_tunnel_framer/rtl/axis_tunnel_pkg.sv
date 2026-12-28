`ifndef AXIS_TUNNEL_PKG_SV
`define AXIS_TUNNEL_PKG_SV

package axis_tunnel_pkg;

  parameter int TUNNEL_HDR_BYTES = 16;

  // Tunnel Opcodes (Bit[7] = 0: Request, Bit[7] = 1: Response)
  typedef enum logic [7:0] {
    TUNNEL_OP_WRITE_REQ   = 8'h01,
    TUNNEL_OP_READ_REQ    = 8'h02,
    TUNNEL_OP_STATUS_REQ  = 8'h03,
    TUNNEL_OP_WRITE_RESP  = 8'h81,
    TUNNEL_OP_READ_RESP   = 8'h82,
    TUNNEL_OP_STATUS_RESP = 8'h83
  } tunnel_opcode_e;

  // Unified Bus-Agnostic Status Codes
  typedef enum logic [7:0] {
    TUNNEL_STS_OK          = 8'h00, // AXI OKAY / AHB OKAY
    TUNNEL_STS_ACCESS_ERR  = 8'h01, // Out-of-range / denied address -> DECERR / SLVERR
    TUNNEL_STS_BUS_ERR     = 8'h02, // Downstream slave error -> SLVERR / AHB ERROR
    TUNNEL_STS_INVALID_REQ = 8'h03  // Malformed header, oversized length, or disabled role
  } tunnel_status_e;

  // Transfer Attributes Byte (Byte 2)
  // [0]   : 0 = Incrementing (INCR), 1 = Fixed/FIFO (FIXED)
  // [3:1] : Preferred beat size hint (0 = adapter default, 2 = 32b, 3 = 64b, etc.)
  // [7:4] : DFT / Reserved flags (for STATUS_REQ: [7:4] can request synthetic error code)
  typedef struct packed {
    logic [3:0] dft_flags;
    logic [2:0] size_hint;
    logic       fixed_addr;
  } tunnel_attr_t;

endpackage

`endif
