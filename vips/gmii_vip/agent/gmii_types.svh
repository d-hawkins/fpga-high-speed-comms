`ifndef GMII_TYPES_SVH
`define GMII_TYPES_SVH

typedef enum {
  GMII_MODE_MASTER,
  GMII_MODE_SLAVE,
  GMII_MODE_MONITOR
} gmii_mode_e;

typedef enum {
  GMII_SPEED_1000M, // 8-bit octets @ 125 MHz
  GMII_SPEED_100M,  // 4-bit MII nibbles @ 25 MHz (or clk_en)
  GMII_SPEED_10M    // 4-bit MII nibbles @ 2.5 MHz (or clk_en)
} gmii_speed_e;

`endif
