`timescale 1ns / 1ps  // Set simulation time precision (1ns resolution, 1ps accuracy)

module pwm_timer_core_tb();
    // ================== Clock and Reset ==================
    reg         i_clk = 0;  // Main system clock (initialized to 0)
    reg         i_rst = 1;  // Active-high reset (initialized to 1 for reset state)
    
    // ================== Wishbone Interface ==================
    reg         i_wb_cyc = 0;   // Bus cycle indicator (active during transaction)
    reg         i_wb_stb = 0;   // Transfer strobe (valid data transfer)
    reg         i_wb_we  = 0;   // Write enable (1=write, 0=read)
    reg  [15:0] i_wb_adr = 0;   // Word-aligned address bus
    reg  [15:0] i_wb_data = 0;  // 16-bit data input
    wire        o_wb_ack;       // Transfer acknowledgment
    
    // ================== External Signals ==================
    reg         i_extclk = 0;     // Optional external clock input
    reg  [15:0] i_DC = 0;         // External duty cycle value
    reg         i_DC_valid = 0;   // Valid signal for external duty cycle
    
    // ================== Core Output ==================
    wire        o_pwm;  // PWM output / timer interrupt
    
    // ================== Test Parameters ==================
    localparam CLK_PERIOD = 20;      // 50 MHz system clock period (20ns)
    localparam EXT_CLK_PERIOD = 30;  // ~33 MHz external clock period (30ns)
    
    // ================== Device Under Test ==================
    // Instantiate the PWM timer core module
    pwm_timer_core dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_adr(i_wb_adr),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .i_extclk(i_extclk),
        .i_DC(i_DC),
        .i_DC_valid(i_DC_valid),
        .o_pwm(o_pwm)
    );

    // ================== Assertion Binding ==================
    // Bind SystemVerilog assertions to the DUT for formal verification
    bind pwm_timer_core pwm_timer_assertions sva (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_adr(i_wb_adr),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .i_extclk(i_extclk),
        .i_DC(i_DC),
        .i_DC_valid(i_DC_valid),
        .o_pwm(o_pwm)
    );

    // ================== Clock Generation ==================
    // Generate 50MHz system clock
    always begin 
        #(CLK_PERIOD/2) i_clk = ~i_clk;  // Toggle every half period
    end

    // Generate ~33MHz external clock
    always begin 
        #(EXT_CLK_PERIOD/2) i_extclk = ~i_extclk;  // Toggle every half period
    end

    // ================== Wishbone Write Task ==================
    // Task to perform Wishbone write transactions
    task wb_write;
        input [15:0] addr;  // Register address to write
        input [15:0] data;  // Data to write
        begin
            @(posedge i_clk);  // Synchronize to clock
            i_wb_cyc  <= 1;    // Start bus cycle
            i_wb_stb  <= 1;    // Strobe valid
            i_wb_we   <= 1;    // Write operation
            i_wb_adr  <= addr; // Set address
            i_wb_data <= data; // Set data
            @(posedge i_clk);  // Wait one cycle
            while (!o_wb_ack) @(posedge i_clk);  // Wait for acknowledgment
            i_wb_cyc <= 0;     // End bus cycle
            i_wb_stb <= 0;     // End transfer
            $display("[%0t] WRITE: Addr=0x%04h, Data=0x%04h", $time, addr, data);
        end
    endtask
    
    // ================== Divider Test Task ==================
    // Task to test clock divider functionality
    task test_divider(input [15:0] divisor);
    begin
        // 1. Reset and configure
        assert_reset;
        wb_write(16'h0004, 16'h0014);  // Set period = 20
        wb_write(16'h0006, 16'h000A);  // Set duty cycle (50%)
        wb_write(16'h0002, divisor);   // Set divider
        
        // 2. Enable PWM
        wb_write(16'h0000, 16'h0016);  // PWM enable
        
        // 3. Verify timing
        $display("\nTesting divider=%0d", divisor);
        #3000;  // Allow time for observation
    end
    endtask

    // ================== Main Test Sequence ==================
    initial begin
        // Initialize with reset
        assert_reset;
        
        // Test 1: Basic PWM Mode with Internal Clock
        $display("\n=== TEST 1: PWM Mode ===");
        wb_write(16'h0004, 16'h000E);  // Set period = 14
        wb_write(16'h0006, 16'h0007);  // Set duty cycle = 7 (50%)
        wb_write(16'h0000, 16'h0016);  // Enable PWM mode (ctrl: 0001_0110)
        #1000;  // Observe for 1us

        // Test 2: PWM Mode with External Clock
        $display("\n=== TEST 2: PWM Mode (External Clock) ===");
        wb_write(16'h0000, 16'h0017);  // Enable ext clock (ctrl: 0001_0111)
        #1000;

        // Test 3: PWM Mode with External Duty Cycle
        $display("\n=== TEST 3: PWM Mode (External DC) ===");
        wb_write(16'h0000, 16'h0076);  // Enable ext DC (ctrl: 0111_0110)
        i_DC_valid = 1'b1;             // Validate external DC
        i_DC = 16'd10;                 // Set external duty cycle = 10
        #1000;        
        
        // Test 4: clock divider functionality
        test_divider(16'd0006);  // Test with divider = 6
        test_divider(16'd0009);  // Test with divider = 9
        test_divider(16'd0030);  // Test with divider = 30

        // Reset before timer tests
        assert_reset;

        // Test 5: Timer Mode (One-shot)
        $display("\n=== TEST 4: Timer Mode (One-shot) ===");
        wb_write(16'h0000, 16'h003C);  // Enable timer mode (ctrl: 0011_1100)
        wb_write(16'h0004, 16'h000A);  // Set period = 10
        #1000;

        // Test 6: Timer Mode with External Clock
        $display("\n=== TEST 5: Timer Mode (Ext Clock) ===");
        wb_write(16'h0000, 16'h003D);  // Enable ext clock (ctrl: 0011_1101)
        wb_write(16'h0004, 16'h000A);  // Set period = 10
        #1000;

        // Test 7: Timer Interrupt Clear
        $display("\n=== TEST 6: Timer IRQ Clear ===");
        wb_write(16'h0000, 16'h0000);  // Clear IRQ (ctrl: 0000_0000)
        #1000;
        
        $display("\n=== TESTS COMPLETE ===");
        $finish;  // End simulation
    end
    
    // ================== Output Monitor ==================
    // Monitor PWM/timer output and display status
    always @(posedge i_clk) begin
        if (dut.pwm_mode && dut.pwm_output_en)
            // PWM mode: Show counter and duty cycle
            $display("[%0t] PWM: %b (Counter=%0d/%0d) dc = %d", 
                    $time, o_pwm, dut.pwm_counter, dut.period, dut.duty_cycle);
        else if (!dut.pwm_mode && dut.pwm_output_en)
            // Timer mode: Show counter value
            $display("[%0t] Timer IRQ: %b (Counter=%0d)", 
                    $time, o_pwm, dut.time_counter);
    end

    // ================== Reset Task ==================
    // Task to assert and release reset
    task assert_reset;
        i_rst = 1;  // Assert reset
        #100;       // Hold for 100ns
        i_rst = 0;  // Release reset
    endtask

endmodule