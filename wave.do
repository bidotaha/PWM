onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /pwm_timer_core_tb/i_clk
add wave -noupdate /pwm_timer_core_tb/i_rst
add wave -noupdate /pwm_timer_core_tb/i_wb_cyc
add wave -noupdate /pwm_timer_core_tb/i_wb_stb
add wave -noupdate /pwm_timer_core_tb/i_wb_we
add wave -noupdate /pwm_timer_core_tb/i_wb_adr
add wave -noupdate /pwm_timer_core_tb/i_wb_data
add wave -noupdate /pwm_timer_core_tb/o_wb_ack
add wave -noupdate /pwm_timer_core_tb/o_wb_data
add wave -noupdate /pwm_timer_core_tb/i_extclk
add wave -noupdate /pwm_timer_core_tb/i_DC
add wave -noupdate /pwm_timer_core_tb/i_DC_valid
add wave -noupdate /pwm_timer_core_tb/dut/ctrl
add wave -noupdate /pwm_timer_core_tb/dut/divisor
add wave -noupdate /pwm_timer_core_tb/dut/period
add wave -noupdate /pwm_timer_core_tb/dut/dc
add wave -noupdate /pwm_timer_core_tb/dut/clk_selected
add wave -noupdate /pwm_timer_core_tb/dut/clk_pwm
add wave -noupdate /pwm_timer_core_tb/dut/pwm_mode
add wave -noupdate /pwm_timer_core_tb/o_pwm
add wave -noupdate /pwm_timer_core_tb/dut/counter_enable
add wave -noupdate /pwm_timer_core_tb/dut/timer_continuous
add wave -noupdate /pwm_timer_core_tb/dut/pwm_output_en
add wave -noupdate /pwm_timer_core_tb/dut/irq_clear
add wave -noupdate /pwm_timer_core_tb/dut/dc_select
add wave -noupdate /pwm_timer_core_tb/dut/counter_reset
add wave -noupdate /pwm_timer_core_tb/dut/clk_divided
add wave -noupdate /pwm_timer_core_tb/dut/duty_cycle
add wave -noupdate /pwm_timer_core_tb/dut/interrupt_flag
add wave -noupdate /pwm_timer_core_tb/dut/pwm_counter
add wave -noupdate /pwm_timer_core_tb/dut/time_counter
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {2520366 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {2995852 ps} {3452850 ps}
