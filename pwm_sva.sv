module pwm_timer_assertions (
    input  logic        i_clk,
    input  logic        i_rst,
    input  logic        i_wb_cyc,
    input  logic        i_wb_stb,
    input  logic        i_wb_we,
    input  logic [15:0] i_wb_adr,
    input  logic [15:0] i_wb_data,
    input  logic        o_wb_ack,
    input  logic        i_extclk,
    input  logic [15:0] i_DC,
    input  logic        i_DC_valid,
    input  logic        o_pwm
);

//==================================================
// Signal Declarations (using assign for better compatibility)
//==================================================
wire clk_selected;
wire pwm_mode;
wire enable;
wire timer_continuous;
wire out_en;
wire intr_flag;
wire duty_cycle_en;
wire reset_core;
wire clk_pwm;
wire clk_divided;
wire [15:0] pwm_counter;
wire [15:0] time_counter;
wire [15:0] duty_cycle;
wire [15:0] period;
wire [15:0] divisor;
wire [7:0] ctrl;

assign clk_selected     = pwm_timer_core.ctrl[0];
assign pwm_mode         = pwm_timer_core.ctrl[1];
assign enable           = pwm_timer_core.ctrl[2];
assign timer_continuous = pwm_timer_core.ctrl[3];
assign out_en           = pwm_timer_core.ctrl[4];
assign intr_flag        = ~pwm_timer_core.ctrl[5];  // Changed to use actual interrupt flag
assign duty_cycle_en    = pwm_timer_core.ctrl[6];
assign reset_core       = pwm_timer_core.ctrl[7];
assign clk_pwm         = pwm_timer_core.clk_pwm;
assign clk_divided     = pwm_timer_core.clk_divided;
assign pwm_counter     = pwm_timer_core.pwm_counter;
assign time_counter    = pwm_timer_core.time_counter;
assign duty_cycle      = pwm_timer_core.duty_cycle;
assign period          = pwm_timer_core.period;
assign divisor         = pwm_timer_core.divisor;
assign ctrl            = pwm_timer_core.ctrl;

//==================================================
// Original Assertions (Organized)
//==================================================

//--------------------------------------------------
// A1: PWM counter resets when reaching period
//--------------------------------------------------
property counter_bounds_pwm;
  @(posedge clk_divided) disable iff (i_rst)
    (pwm_mode && enable && pwm_counter >= period - 1)
      |=> pwm_counter == 16'd0;
endproperty
assert property (counter_bounds_pwm)
  else $error("❌ Timer mode: Counter didn't reset at period!");

//--------------------------------------------------
// A2: Timer counter wraps to 0 when period is reached
//--------------------------------------------------
property counter_bounds_timer;
  @(posedge clk_divided) disable iff (i_rst)
    (!pwm_mode && enable && (!intr_flag || timer_continuous) && time_counter >= period)
      |=> time_counter == 16'd0;
endproperty
assert property (counter_bounds_timer)
  else $error("❌ PWM mode: Counter didn't reset at period!");

//--------------------------------------------------
// A3: o_pwm must be LOW if output is disabled
//--------------------------------------------------
property pwm_disabled_when_output_disabled;
  @(posedge clk_divided) disable iff (i_rst)
    !out_en |=> o_pwm == 1'b0;
endproperty
assert property (pwm_disabled_when_output_disabled)
  else $error("❌ PWM output active when disabled!");

//--------------------------------------------------
// A4: duty_cycle = i_DC when external DC selected
//--------------------------------------------------
property external_dc_selected;
  @(posedge clk_divided) disable iff (i_rst)
    (duty_cycle_en && i_DC_valid) |=> duty_cycle == i_DC;
endproperty
assert property (external_dc_selected)
  else $error("❌ External DC not applied correctly!");

//--------------------------------------------------
// A5: Interrupt flag must be set at end of time_counter
//--------------------------------------------------
property pwm_output_timer_mode;
  @(posedge clk_divided) disable iff (i_rst)
    (!pwm_mode && enable && time_counter >= period - 1)
      |=> pwm_timer_core.interrupt_flag == 1'b1;
endproperty
assert property (pwm_output_timer_mode)
  else $error("❌ Timer mode: interrupt_flag not set correctly!");

//--------------------------------------------------
// A6: duty_cycle = internal DC when external not selected
//--------------------------------------------------
property internal_dc_selected;
  @(posedge clk_divided) disable iff (i_rst)
    (!duty_cycle_en && !i_DC_valid) |=> duty_cycle == pwm_timer_core.dc;
endproperty
assert property (internal_dc_selected)
  else $error("❌ Internal DC not used correctly!");

//--------------------------------------------------
// A7: clk_pwm = i_extclk when clk_selected is 1
//--------------------------------------------------
property clk_mux_ext;
  @(posedge clk_divided) disable iff (i_rst)
    clk_selected == 1 |-> clk_pwm == i_extclk;
endproperty
assert property (clk_mux_ext)
  else $error("❌ clk_pwm should be i_extclk!");

//--------------------------------------------------
// A8: clk_pwm = i_clk when clk_selected is 0
//--------------------------------------------------
property clk_mux_int;
  @(posedge clk_divided) disable iff (i_rst)
    clk_selected == 0 |-> clk_pwm == i_clk;
endproperty
assert property (clk_mux_int)
  else $error("❌ clk_pwm should be i_clk!");

//--------------------------------------------------
// A9: o_pwm remains 0 when output is disabled
//--------------------------------------------------
property pwm_stable_when_disabled;
  @(posedge clk_divided) disable iff (i_rst)
    !out_en |=> o_pwm == 1'b0;
endproperty
assert property (pwm_stable_when_disabled)
  else $error("❌ o_pwm active while output disabled!");

//--------------------------------------------------
// A10: o_wb_ack only high during valid cycle & strobe
//--------------------------------------------------
property wb_ack_validity;
  @(posedge clk_divided) disable iff (i_rst)
    o_wb_ack |-> (i_wb_cyc && i_wb_stb);
endproperty
assert property (wb_ack_validity)
  else $error("❌ o_wb_ack asserted without valid cycle/strobe!");

//--------------------------------------------------
// A11: Reset values check (NEW)
//--------------------------------------------------
property reset_values;
    @(posedge clk_divided) i_rst |=> 
        (divisor == 0) &&
        (period == 0) &&
        (pwm_timer_core.dc == 0) &&
        (pwm_counter == 0) &&
        (time_counter == 0) &&
        (o_pwm == 0);
endproperty
assert property (reset_values) else $error("❌ Reset values not correct");


//--------------------------------------------------
// A12: PWM output disabled during reset (NEW)
//--------------------------------------------------
property pwm_disabled_during_reset;
    @(posedge clk_divided) i_rst |=> !o_pwm;
endproperty
assert property (pwm_disabled_during_reset) 
    else $error("❌ PWM output not disabled during reset");

endmodule