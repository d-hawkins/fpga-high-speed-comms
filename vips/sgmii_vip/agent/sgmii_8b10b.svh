`ifndef SGMII_8B10B_SVH
`define SGMII_8B10B_SVH

class sgmii_8b10b_codec;
  // Standard IEEE 802.3 Clause 36 5b/6b and 3b/4b encoder/decoder
  // Bit ordering: bit[0]=a (transmitted first) .. bit[9]=j (transmitted last)

  static function logic [9:0] rev10(input logic [9:0] msb_first);
    logic [9:0] lsb_first;
    for (int i = 0; i < 10; i++) lsb_first[i] = msb_first[9 - i];
    return lsb_first;
  endfunction

  static function int ones10(input logic [9:0] v);
    int c = 0;
    for (int i = 0; i < 10; i++) if (v[i]) c++;
    return c;
  endfunction

  static function logic [9:0] encode(input logic [7:0] data_in, input logic is_k, inout logic rd);
    logic [4:0] x;
    logic [2:0] y;
    logic [5:0] code6; // abcdei (MSB=a)
    logic [3:0] code4; // fghj   (MSB=f)
    int disp6;
    logic rd_mid;
    logic [9:0] msb_code;

    x = data_in[4:0];
    y = data_in[7:5];

    // 5b/6b Encoding (Clause 36 Table 36-1a / 36-2)
    if (is_k) begin
      case (data_in)
        8'h1C, 8'h3C, 8'h5C, 8'h7C, 8'h9C, 8'hBC, 8'hDC, 8'hFC: // K28.y
          code6 = (rd == 1'b0) ? 6'b001111 : 6'b110000;
        8'hF7, 8'hFB, 8'hFD, 8'hFE: // K23.7, K27.7, K29.7, K30.7 (x=23,27,29,30)
          begin
            case (x)
              5'd23: code6 = (rd == 1'b0) ? 6'b111010 : 6'b000101;
              5'd27: code6 = (rd == 1'b0) ? 6'b110110 : 6'b001001;
              5'd29: code6 = (rd == 1'b0) ? 6'b101110 : 6'b010001;
              5'd30: code6 = (rd == 1'b0) ? 6'b011110 : 6'b100001;
              default: code6 = 6'b001111;
            endcase
          end
        default: code6 = (rd == 1'b0) ? 6'b001111 : 6'b110000;
      endcase
    end else begin
      case (x)
        5'd0:  code6 = (rd == 1'b0) ? 6'b100111 : 6'b011000;
        5'd1:  code6 = (rd == 1'b0) ? 6'b011101 : 6'b100010;
        5'd2:  code6 = (rd == 1'b0) ? 6'b101101 : 6'b010010;
        5'd3:  code6 = 6'b110001;
        5'd4:  code6 = (rd == 1'b0) ? 6'b110101 : 6'b001010;
        5'd5:  code6 = 6'b101001;
        5'd6:  code6 = 6'b011001;
        5'd7:  code6 = (rd == 1'b0) ? 6'b111000 : 6'b000111;
        5'd8:  code6 = (rd == 1'b0) ? 6'b111001 : 6'b000110;
        5'd9:  code6 = 6'b100101;
        5'd10: code6 = 6'b010101;
        5'd11: code6 = 6'b110100;
        5'd12: code6 = 6'b001101;
        5'd13: code6 = 6'b101100;
        5'd14: code6 = 6'b011100;
        5'd15: code6 = (rd == 1'b0) ? 6'b010111 : 6'b101000;
        5'd16: code6 = (rd == 1'b0) ? 6'b011011 : 6'b100100;
        5'd17: code6 = 6'b100011;
        5'd18: code6 = 6'b010011;
        5'd19: code6 = 6'b110010;
        5'd20: code6 = 6'b001011;
        5'd21: code6 = 6'b101010;
        5'd22: code6 = 6'b011010;
        5'd23: code6 = (rd == 1'b0) ? 6'b111010 : 6'b000101;
        5'd24: code6 = (rd == 1'b0) ? 6'b110011 : 6'b001100;
        5'd25: code6 = 6'b100110;
        5'd26: code6 = 6'b010110;
        5'd27: code6 = (rd == 1'b0) ? 6'b110110 : 6'b001001;
        5'd28: code6 = 6'b001110;
        5'd29: code6 = (rd == 1'b0) ? 6'b101110 : 6'b010001;
        5'd30: code6 = (rd == 1'b0) ? 6'b011110 : 6'b100001;
        5'd31: code6 = (rd == 1'b0) ? 6'b101011 : 6'b010100;
      endcase
    end

    // Intermediate running disparity after 6b sub-block
    disp6 = 0;
    for (int i = 0; i < 6; i++) disp6 += (code6[i] ? 1 : -1);
    rd_mid = (disp6 > 0) ? 1'b1 : ((disp6 < 0) ? 1'b0 : rd);

    // 3b/4b Encoding (Clause 36 Table 36-1b / 36-2)
    if (is_k) begin
      case (y)
        3'd0: code4 = (rd_mid == 1'b0) ? 4'b0100 : 4'b1011; // K28.0
        3'd1: code4 = (rd_mid == 1'b0) ? 4'b0110 : 4'b1001; // K28.1
        3'd2: code4 = (rd_mid == 1'b0) ? 4'b1010 : 4'b0101; // K28.2
        3'd3: code4 = (rd_mid == 1'b0) ? 4'b0011 : 4'b1100; // K28.3
        3'd4: code4 = (rd_mid == 1'b0) ? 4'b0010 : 4'b1101; // K28.4
        3'd5: code4 = (rd_mid == 1'b0) ? 4'b0101 : 4'b1010; // K28.5
        3'd6: code4 = (rd_mid == 1'b0) ? 4'b1001 : 4'b0110; // K28.6
        3'd7: code4 = (rd_mid == 1'b0) ? 4'b0111 : 4'b1000; // K28.7, K23.7, K27.7, K29.7, K30.7
      endcase
    end else begin
      case (y)
        3'd0: code4 = (rd_mid == 1'b0) ? 4'b1011 : 4'b0100;
        3'd1: code4 = 4'b1001;
        3'd2: code4 = 4'b0101;
        3'd3: code4 = (rd_mid == 1'b0) ? 4'b1100 : 4'b0011;
        3'd4: code4 = (rd_mid == 1'b0) ? 4'b1101 : 4'b0010;
        3'd5: code4 = 4'b1010;
        3'd6: code4 = 4'b0110;
        3'd7: begin
          bit use_alt = ((rd_mid == 1'b0) && (x inside {5'd17, 5'd18, 5'd20})) ||
                        ((rd_mid == 1'b1) && (x inside {5'd11, 5'd13, 5'd14}));
          if (use_alt) begin
            code4 = (rd_mid == 1'b0) ? 4'b0111 : 4'b1000;
          end else begin
            code4 = (rd_mid == 1'b0) ? 4'b1110 : 4'b0001;
          end
        end
      endcase
    end

    msb_code = {code6, code4};
    begin
      int ones = ones10(msb_code);
      if (ones > 5)      rd = 1'b1;
      else if (ones < 5) rd = 1'b0;
    end

    return rev10(msb_code); // Return bit[0]=a .. bit[9]=j
  endfunction

  // O(1) Precomputed 1024-entry Decoder Lookup Table
  static bit         lut_ready = 1'b0;
  static logic [7:0] dec_data_lut[1024];
  static bit         dec_isk_lut[1024];
  static bit         dec_val_lut[1024];

  static function void init_lut();
    logic rd_try;
    logic [9:0] c;
    logic [7:0] k_list[11] = '{8'h1C, 8'h3C, 8'h5C, 8'h7C, 8'h9C, 8'hBC, 8'hDC, 8'hF7, 8'hFB, 8'hFD, 8'hFE};

    for (int i = 0; i < 1024; i++) begin
      dec_data_lut[i] = 8'h00;
      dec_isk_lut[i]  = 1'b0;
      dec_val_lut[i]  = 1'b0;
    end

    // Populate all 256 Data octets (RD- and RD+)
    for (int d = 0; d < 256; d++) begin
      rd_try = 1'b0;
      c = encode(d[7:0], 1'b0, rd_try);
      dec_data_lut[c] = d[7:0];
      dec_isk_lut[c]  = 1'b0;
      dec_val_lut[c]  = 1'b1;

      rd_try = 1'b1;
      c = encode(d[7:0], 1'b0, rd_try);
      dec_data_lut[c] = d[7:0];
      dec_isk_lut[c]  = 1'b0;
      dec_val_lut[c]  = 1'b1;
    end

    // Populate all 11 valid K-characters (RD- and RD+)
    for (int k = 0; k < 11; k++) begin
      rd_try = 1'b0;
      c = encode(k_list[k], 1'b1, rd_try);
      dec_data_lut[c] = k_list[k];
      dec_isk_lut[c]  = 1'b1;
      dec_val_lut[c]  = 1'b1;

      rd_try = 1'b1;
      c = encode(k_list[k], 1'b1, rd_try);
      dec_data_lut[c] = k_list[k];
      dec_isk_lut[c]  = 1'b1;
      dec_val_lut[c]  = 1'b1;
    end

    lut_ready = 1'b1;
  endfunction

  static function bit decode(input logic [9:0] code10, output logic [7:0] data_out, output logic is_k);
    if (!lut_ready) init_lut();
    data_out = dec_data_lut[code10];
    is_k     = dec_isk_lut[code10];
    return dec_val_lut[code10];
  endfunction
endclass

`endif
