module ClkDiv (
    output reg output_clk,       // Divided clock output
    input reference_clk,        // Input reference clock
    input reset,                // Active-high reset
    input [15:0] division_ratio // Division ratio (1=bypass, 2+=divide)
);
    // ============== Internal Registers ==============
    reg [15:0] count;          // Counter for clock division
    reg odd_togglo;            // Phase control for odd division
    reg divided_clk;           // Internal divided clock signal
    
    // ============== Control Signals ==============
    wire enable;               // Division enable (0=bypass mode)
    wire [4:0] division_ratio_by_2; // Half division ratio (for even/odd handling)
    
    // Calculate half of division ratio (floor division by 2)
    assign division_ratio_by_2 = (division_ratio >> 1);
    
    // Enable division when ratio is neither 0 nor 1
    assign enable = (division_ratio != 16'h1) & (division_ratio != 16'h0);

    // ============== Clock Division Logic ==============
    always @(posedge reference_clk, posedge reset) begin
        if (reset) begin
            // Reset all internal states
            divided_clk <= 1'b0;
            odd_togglo <= 1'b1;  // Start with first phase for odd division
            count <= 16'b0;
        end
        else begin
            if (enable) begin
                // Even division (50% duty cycle)
                if ((~division_ratio[0]) & (count == division_ratio_by_2 - 1'b1)) begin
                    divided_clk <= ~divided_clk;  // Toggle output
                    count <= 0;                   // Reset counter
                end
                // Odd division (~50% duty cycle)
                else if ((division_ratio[0]) & 
                        (((count == division_ratio_by_2 - 1'b1) & odd_togglo) | 
                         ((count == division_ratio_by_2) & ~odd_togglo))) begin
                    divided_clk <= ~divided_clk;  // Toggle output
                    odd_togglo <= ~odd_togglo;    // Switch phase
                    count <= 0;                   // Reset counter
                end
                else begin
                    count <= count + 1;  // Increment counter
                end
            end
        end  
    end

    // ============== Output Selection Logic ==============
    always @(reference_clk) begin
        if (enable) begin
            // In division mode: output the divided clock
            output_clk = divided_clk;
        end
        else begin
            // In bypass mode: output reference clock directly
            output_clk = reference_clk;
        end
    end
endmodule