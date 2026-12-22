`ifndef AXIS_TYPES_SVH
`define AXIS_TYPES_SVH

`ifndef AXIS_MAX_DATA_W
  `define AXIS_MAX_DATA_W 1024
`endif

`ifndef AXIS_MAX_KEEP_W
  `define AXIS_MAX_KEEP_W (`AXIS_MAX_DATA_W / 8)
`endif

`ifndef AXIS_MAX_ID_W
  `define AXIS_MAX_ID_W 32
`endif

`ifndef AXIS_MAX_DEST_W
  `define AXIS_MAX_DEST_W 32
`endif

`ifndef AXIS_MAX_USER_W
  `define AXIS_MAX_USER_W 128
`endif

typedef enum {
  AXIS_MODE_MASTER,
  AXIS_MODE_SLAVE,
  AXIS_MODE_MONITOR
} axis_mode_e;

typedef enum {
  AXIS_IDLE_ZERO,
  AXIS_IDLE_HOLD,
  AXIS_IDLE_RAND
} axis_idle_mode_e;

typedef enum {
  AXIS_TREADY_ALWAYS_HIGH,
  AXIS_TREADY_RAND_PER_BEAT,
  AXIS_TREADY_FREE_RUNNING_RAND
} axis_tready_mode_e;

`endif
