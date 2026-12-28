onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Clock & Reset}
add wave -noupdate /tb_top/aclk
add wave -noupdate /tb_top/aresetn

add wave -noupdate -divider {Ethernet RX / TX Streams}
add wave -noupdate -radix hexadecimal /tb_top/s_eth_if/tdata
add wave -noupdate                    /tb_top/s_eth_if/tvalid
add wave -noupdate                    /tb_top/s_eth_if/tready
add wave -noupdate                    /tb_top/s_eth_if/tlast
add wave -noupdate -radix hexadecimal /tb_top/m_eth_if/tdata
add wave -noupdate                    /tb_top/m_eth_if/tvalid
add wave -noupdate                    /tb_top/m_eth_if/tready
add wave -noupdate                    /tb_top/m_eth_if/tlast

add wave -noupdate -divider {Master Cmd / Resp}
add wave -noupdate -radix hexadecimal /tb_top/m_cmd_opcode
add wave -noupdate -radix hexadecimal /tb_top/m_cmd_tag
add wave -noupdate -radix unsigned    /tb_top/m_cmd_byte_len
add wave -noupdate -radix hexadecimal /tb_top/m_cmd_addr
add wave -noupdate                    /tb_top/m_cmd_valid
add wave -noupdate                    /tb_top/m_cmd_ready
add wave -noupdate -radix hexadecimal /tb_top/s_resp_tag
add wave -noupdate -radix hexadecimal /tb_top/s_resp_status
add wave -noupdate                    /tb_top/s_resp_valid
add wave -noupdate                    /tb_top/s_resp_ready

add wave -noupdate -divider {Slave Req / Rsp}
add wave -noupdate -radix hexadecimal /tb_top/s_req_opcode
add wave -noupdate -radix hexadecimal /tb_top/s_req_tag
add wave -noupdate -radix hexadecimal /tb_top/s_req_addr
add wave -noupdate                    /tb_top/s_req_valid
add wave -noupdate                    /tb_top/s_req_ready
add wave -noupdate -radix hexadecimal /tb_top/m_rsp_opcode
add wave -noupdate -radix hexadecimal /tb_top/m_rsp_tag
add wave -noupdate -radix hexadecimal /tb_top/m_rsp_status
add wave -noupdate                    /tb_top/m_rsp_valid
add wave -noupdate                    /tb_top/m_rsp_ready

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 260
configure wave -valuecolwidth 140
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {1000 ns}
