module pwm_timer_core (
    // ============== Wishbone B4 Slave Interface ==============
    input               i_clk,          // Main system clock (50MHz typical)
    input               i_rst,          // Active-high synchronous reset
    input               i_wb_cyc,       // Bus cycle indicator (active during transaction)
    input               i_wb_stb,       // Transfer strobe (valid data transfer)
    input               i_wb_we,        // Write enable (1=write, 0=read)
    input        [15:0] i_wb_adr,       // Word-aligned address bus
    input        [15:0] i_wb_data,      // 16-bit data input
    output              o_wb_ack,       // Transfer acknowledgment

    // ============== External Interfaces ==============
    input               i_extclk,       // Optional external clock input
    input        [15:0] i_DC,           // External duty cycle value
    input               i_DC_valid,     // Valid signal for external duty cycle

    // ============== Core Output ==============
    output  reg          o_pwm           // PWM output / timer interrupt
);

    // ============== Control Registers ==============
    reg  [7:0]  ctrl;       // Control register (bit-mapped)
    reg  [15:0] divisor;    // Clock divider value
    reg  [15:0] period;     // PWM period / timer target value
    reg  [15:0] dc;         // Duty cycle register value

    // ============== Control Bit Decoding ==============
    wire        clk_selected;       // 0=WB clock, 1=external clock
    wire        pwm_mode;           // 0=timer mode, 1=PWM mode
    wire        counter_enable;     // 1=enable counting
    wire        timer_continuous;   // 1=continuous timer mode
    wire        pwm_output_en;      // 1=enable PWM output
    wire        irq_clear;          // Active-low interrupt clear
    wire        dc_select;          // 0=internal DC, 1=external DC
    wire        counter_reset;      // 1=reset counters

    assign clk_selected     = ctrl[0];
    assign pwm_mode         = ctrl[1];
    assign counter_enable   = ctrl[2];
    assign timer_continuous = ctrl[3];
    assign pwm_output_en    = ctrl[4];
    assign irq_clear        = ~ctrl[5];  // Active-low clear
    assign dc_select        = ctrl[6];
    assign counter_reset    = ctrl[7];

    // ============== Memory Map ==============
    parameter addr_ctrl    = 16'h0000;  // Control register
    parameter addr_divisor = 16'h0002;  // Clock divisor
    parameter addr_period  = 16'h0004;  // Period register
    parameter addr_dc      = 16'h0006;  // Duty cycle register

    // ============== Clock Domain Signals ==============
    wire clk_pwm;           // Selected clock (WB or external)
    wire clk_divided;       // Divided clock output
    reg [15:0] pwm_counter; // PWM mode counter
    reg [15:0] time_counter; // Timer mode counter
    wire [15:0] duty_cycle; // Selected duty cycle value
    reg interrupt_flag;     // Timer interrupt status

    // ============== Module 1: Clock Selection MUX ==============
    // Selects between Wishbone clock and external clock
    assign clk_pwm = (clk_selected) ? i_extclk : i_clk;

    // ============== Module 2: Clock Divider ==============
    // Divides the selected clock by 'divisor' value
    ClkDiv M0(
        .output_clk(clk_divided),
        .reference_clk(clk_pwm),
        .reset(i_rst),
        .division_ratio(divisor)
    );

    // ============== Module 3: PWM Mode Counter ==============
    // 16-bit counter for PWM mode operation
    always @(posedge clk_divided or posedge i_rst) begin
        if (i_rst || counter_reset) begin
            pwm_counter <= 16'b0;  // Synchronous reset
        end
        else if (counter_enable && pwm_mode) begin
            pwm_counter <= (pwm_counter >= period-1) ? 16'b0 : pwm_counter + 1;
        end
    end

    // ============== Module 4: Timer Mode Counter ==============
    // 16-bit counter for timer mode operation
    always @(posedge clk_divided or posedge i_rst) begin
        if (i_rst || counter_reset) begin
            time_counter <= 16'b0;  // Synchronous reset
        end
        else if (counter_enable && !pwm_mode && ((!interrupt_flag || timer_continuous))) begin
            time_counter <= (time_counter >= period) ? 16'b0 : time_counter + 1;
        end
    end

    // ============== Module 5: Duty Cycle Selection ==============
    // MUX for internal vs external duty cycle
    assign duty_cycle = (dc_select && i_DC_valid) ? i_DC : dc;

    // ============== Module 6: PWM Output Generator ==============
    // Generates PWM waveform or timer interrupts
    always @(posedge clk_divided or posedge i_rst) begin
        if (i_rst) begin
            o_pwm <= 1'b0;  // Reset output
        end
        else if (pwm_output_en) begin
            // PWM Mode: High when counter < duty cycle
            // Timer Mode: Pulse when counter reaches period
            o_pwm <= pwm_mode ? (pwm_counter < duty_cycle) : (time_counter >= period);
        end
        else begin
            o_pwm <= 1'b0;  // Output disabled
        end
    end

    // ============== Module 7: Timer Interrupt Logic ==============
    // Handles timer interrupt generation and clearing
    always @(posedge clk_divided or posedge i_rst) begin
        if (i_rst || counter_reset) begin
            interrupt_flag <= 1'b0;  // Clear on reset
        end
        else if (!pwm_mode && counter_enable && (time_counter >= period-1)) begin
            interrupt_flag <= 1'b1;  // Set at period match
        end
        else if (~irq_clear) begin
            interrupt_flag <= 1'b0;  // Clear when software writes 0 to ctrl[5]
        end
    end

    // ============== Module 8: Wishbone Interface ==============
    // Handles register reads/writes via Wishbone bus
    always @(posedge clk_divided or posedge i_rst) begin
        if (i_rst) begin
            ctrl    <= 8'b0;
            divisor <= 16'b0;
            period  <= 16'b0;
            dc      <= 16'b0;
        end
        else if (i_wb_we) begin
            case (i_wb_adr)
                addr_ctrl:    ctrl    <= {i_wb_data[7:6], interrupt_flag, i_wb_data[4:0]};
                addr_divisor: divisor <= i_wb_data;
                addr_period:  period  <= i_wb_data;
                addr_dc:      dc      <= i_wb_data;
                default:      ctrl    <= i_wb_data;
            endcase
        end
    end

    // ============== Wishbone Acknowledge ==============
    // Combinational acknowledge for single-cycle responses
    assign o_wb_ack = i_wb_cyc && i_wb_stb;

endmodule

