
`timescale 1ns/1ps
`include "cpu.v"

module tb_sudoku;

    reg clk, reset;
    integer cycles, i;

    cpu uut(.clk(clk), .reset(reset));

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (!reset) begin
            cycles = cycles + 1;

            if (cycles % 100 == 0)
                $display("[PROGRESS] Cycles: %0d | PC: %08h",
                         cycles, uut.pc);

            if (cycles >= 2000000) begin
                $display("ERROR: Cycle limit reached");
                $display("Cycles = %0d", cycles);
                $finish;
            end
        end
    end

    initial begin
        clk = 0;
        reset = 1;
        cycles = 0;

        #1;

        $readmemh("puzzle.hex",
                  uut.dmem.data_mem, 256, 271);

        uut.rf.data[2] = 32'd1000;

        #19;
        reset = 0;

        wait (uut.dmem.data_mem[272] == 8'hA5 ||
              uut.dmem.data_mem[272] == 8'hEE);

        #1;

        $display("--------------------------------");
        $display("       CPU EXECUTION RESULTS");
        $display("--------------------------------");

        $display("Cycles = %0d", cycles);
        $display("STATUS=%02x", uut.dmem.data_mem[272]);

        $write("GRID=");

        for (i = 0; i < 16; i = i + 1)
            $write("%0d ", uut.dmem.data_mem[256+i]);

        $display("");
        $display("--------------------------------");

        $finish;
    end

endmodule
