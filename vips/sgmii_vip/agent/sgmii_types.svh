`ifndef SGMII_TYPES_SVH
`define SGMII_TYPES_SVH

typedef enum {
  SGMII_MODE_MASTER,
  SGMII_MODE_MONITOR
} sgmii_mode_e;

typedef enum {
  SGMII_SPEED_1000M, // 1x octet replication (125 MHz byte rate)
  SGMII_SPEED_100M,  // 10x octet replication (12.5 MHz byte rate)
  SGMII_SPEED_10M    // 100x octet replication (1.25 MHz byte rate)
} sgmii_speed_e;

// IEEE 802.3 Clause 36 Special K-Characters
localparam logic [7:0] K28_0 = 8'h1C; // 000_11100
localparam logic [7:0] K28_1 = 8'h3C; // 001_11100
localparam logic [7:0] K28_2 = 8'h5C; // 010_11100
localparam logic [7:0] K28_3 = 8'h7C; // 011_11100
localparam logic [7:0] K28_4 = 8'h9C; // 100_11100
localparam logic [7:0] K28_5 = 8'hBC; // 101_11100 (Comma)
localparam logic [7:0] K28_6 = 8'hDC; // 110_11100
localparam logic [7:0] K28_7 = 8'hFC; // 111_11100
localparam logic [7:0] K23_7 = 8'hF7; // 111_10111 (/R/ Carrier Extend)
localparam logic [7:0] K27_7 = 8'hFB; // 111_11011 (/S/ Start of Packet)
localparam logic [7:0] K29_7 = 8'hFD; // 111_11101 (/T/ End of Packet)
localparam logic [7:0] K30_7 = 8'hFE; // 111_11110 (/V/ Error Propagation)

// Clause 36 Ordered Set Second Octets
localparam logic [7:0] D21_5 = 8'hB5; // /C1/ second byte
localparam logic [7:0] D2_2  = 8'h42; // /C2/ second byte
localparam logic [7:0] D5_6  = 8'hC5; // /I1/ second byte
localparam logic [7:0] D16_2 = 8'h50; // /I2/ second byte

`endif
