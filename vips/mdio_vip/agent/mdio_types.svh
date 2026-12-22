`ifndef MDIO_TYPES_SVH
`define MDIO_TYPES_SVH

typedef enum bit {
  MDIO_CLAUSE_22 = 1'b0,
  MDIO_CLAUSE_45 = 1'b1
} mdio_clause_e;

typedef enum logic [1:0] {
  MDIO_C45_ADDR     = 2'b00,
  MDIO_WRITE        = 2'b01,
  MDIO_READ         = 2'b10,
  MDIO_C45_READ_INC = 2'b11
} mdio_op_e;

typedef enum {
  MDIO_MODE_MASTER,
  MDIO_MODE_SLAVE,
  MDIO_MODE_MONITOR
} mdio_mode_e;

`endif
