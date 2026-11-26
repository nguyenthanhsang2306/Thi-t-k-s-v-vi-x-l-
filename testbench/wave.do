onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Clock, Reset & Test Control}
add wave -noupdate -radix unsigned /tb_top/test_id
add wave -noupdate -radix unsigned /tb_top/cycle_num
add wave -noupdate /tb_top/clk
add wave -noupdate /tb_top/reset
add wave -noupdate /tb_top/monitor_en

add wave -noupdate -divider {Fetch & Program Counter}
add wave -noupdate -radix hexadecimal /tb_top/dut/PC
add wave -noupdate -radix hexadecimal /tb_top/dut/Instr

add wave -noupdate -divider {Controller & Flags}
add wave -noupdate -radix binary /tb_top/dut/arm_core/c/cl/Flags
add wave -noupdate -radix binary /tb_top/dut/arm_core/ALUFlags
add wave -noupdate /tb_top/dut/arm_core/c/cl/CondEx
add wave -noupdate /tb_top/dut/arm_core/PCSrc
add wave -noupdate /tb_top/dut/arm_core/RegWrite
add wave -noupdate /tb_top/dut/MemWrite
add wave -noupdate -radix binary /tb_top/dut/arm_core/ALUControl

add wave -noupdate -divider {Datapath & Data Memory}
add wave -noupdate -radix hexadecimal /tb_top/dut/arm_core/dp/SrcA
add wave -noupdate -radix hexadecimal /tb_top/dut/arm_core/dp/SrcB
add wave -noupdate -radix hexadecimal /tb_top/dut/DataAdr
add wave -noupdate -radix hexadecimal /tb_top/dut/WriteData
add wave -noupdate -radix hexadecimal /tb_top/dut/ReadData
add wave -noupdate -radix hexadecimal /tb_top/dut/arm_core/dp/Result

add wave -noupdate -divider {Verification Scoreboard}
add wave -noupdate /tb_top/mon_valid
add wave -noupdate /tb_top/exp_valid
add wave -noupdate -radix unsigned /tb_top/u_sb/total_pass
add wave -noupdate -radix unsigned /tb_top/u_sb/total_fail

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
configure wave -namecolwidth 240
configure wave -valuecolwidth 110
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
WaveRestoreZoom {0 ps} {600 ns}
