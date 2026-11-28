
module main_decoder(
    input [6:0] op,

    output reg Branch,
    output reg MemRead,
    output reg MemtoReg,
    output reg [1:0] ALUOp,
    output reg MemWrite,
    output reg ALUSrc,
    output reg RegWrite
);

    always @(*) begin

        // Default control signals
        Branch  = 0;
        MemRead = 0;
        MemtoReg = 0;
        ALUOp   = 2'b00;
        MemWrite = 0;
        ALUSrc  = 0;
        RegWrite = 0;

        case(op)

            // R-type: ADD, SUB, AND, OR, XOR, etc.
            7'b0110011: begin
                RegWrite = 1;
                ALUSrc = 0;
                ALUOp = 2'b10;
            end

            // I-type arithmetic: ADDI, ANDI, ORI, etc.
            7'b0010011: begin
                RegWrite = 1;
                ALUSrc = 1;
                ALUOp = 2'b11;
            end

            // Load: LW, LB, LBU
            7'b0000011: begin
                RegWrite = 1;
                ALUSrc = 1;
                MemRead = 1;
                MemtoReg = 1;
                ALUOp = 2'b00;
            end

            // Store: SW, SB
            7'b0100011: begin
                MemWrite = 1;
                ALUSrc = 1;
                ALUOp = 2'b00;
            end

            // Branch instructions
            7'b1100011: begin
                Branch = 1;
                ALUSrc = 0;
                ALUOp = 2'b01;
            end

            default: begin
                // Unsupported instruction: no side effects
            end

        endcase
    end

endmodule
