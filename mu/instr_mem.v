module instr_mem(
    input [31:0] addr,
    output [31:0] instruction
);

    

    reg [31:0] mem [0:1023];

initial begin
    $readmemh("program.hex", mem);
end

assign instruction = mem[addr[11:2]];

endmodule