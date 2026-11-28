//clock.v
`timescale 1ns/1ns

module clock(output reg clk);
    
    initial clk =0;
    always begin
        #10 clk = ~clk;
    end
endmodule