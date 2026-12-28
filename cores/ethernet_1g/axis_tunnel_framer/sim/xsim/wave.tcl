add_wave_group "Clock & Reset"
add_wave -into "Clock & Reset" /tb_top/aclk /tb_top/aresetn

add_wave_group "Ethernet RX / TX"
add_wave -into "Ethernet RX / TX" \
    /tb_top/s_eth_if/tdata /tb_top/s_eth_if/tvalid /tb_top/s_eth_if/tready /tb_top/s_eth_if/tlast \
    /tb_top/m_eth_if/tdata /tb_top/m_eth_if/tvalid /tb_top/m_eth_if/tready /tb_top/m_eth_if/tlast

add_wave_group "Master Cmd / Resp"
add_wave -into "Master Cmd / Resp" \
    /tb_top/m_cmd_opcode /tb_top/m_cmd_tag /tb_top/m_cmd_byte_len /tb_top/m_cmd_addr \
    /tb_top/m_cmd_valid /tb_top/m_cmd_ready \
    /tb_top/s_resp_tag /tb_top/s_resp_status /tb_top/s_resp_valid /tb_top/s_resp_ready
