module ClkDiv_tb ();
    wire output_clk ;
    reg reference_clk;
    reg reset ;
    reg [15:0] division_ratio;

    ClkDiv e (.*);

    initial begin
        reference_clk = 0;
        forever begin
            #5 reference_clk = ~reference_clk;
        end
    end

    initial begin
        reset = 1;
        @(negedge reference_clk);
        reset = 0;
        division_ratio = 16'd7;
        repeat (100) begin
        @(negedge reference_clk);
        end

        @(negedge reference_clk);
        division_ratio = 16'd12;
        repeat (100) begin
        @(negedge reference_clk);        
        end 

        @(negedge reference_clk);
        division_ratio = 16'd0;
        repeat (100) begin
        @(negedge reference_clk);        
        end 

        $stop;
    end

endmodule