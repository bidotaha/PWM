vlib work
vlog pwm_timer_core.v pwm_sva.sv pwm_timer_core_tb.sv +cover -covercells
vsim -voptargs=+acc work.pwm_timer_core_tb -cover 
do wave.do
coverage save pwm_timer_core_tb.ucdb -onexit 
run -all
