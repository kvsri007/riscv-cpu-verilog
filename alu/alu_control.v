
module alu_control(
    input [1:0] ALUOp,
    input [2:0] funct3,
    input [6:0] funct7,
    output reg [3:0] alu_ctrl
);

    localparam ADD  = 4'b0000;
    localparam SUB  = 4'b0001;
    localparam AND_ = 4'b0010;
    localparam OR_  = 4'b0011;
    localparam XOR_ = 4'b0100;
    localparam SLL  = 4'b0101;
    localparam SRL  = 4'b0110;
    localparam SRA  = 4'b0111;
    localparam SLT  = 4'b1000;
    localparam SLTU = 4'b1001;

    always @(*) begin

        case(ALUOp)

            // Load and Store
            2'b00: alu_ctrl = ADD;

            // Branch instructions
            2'b01: begin
                case(funct3)
                    3'b000: alu_ctrl = SUB;
                    3'b001: alu_ctrl = SUB;
                    3'b100: alu_ctrl = SLT;
                    3'b101: alu_ctrl = SLT;
                    3'b110: alu_ctrl = SLTU;
                    3'b111: alu_ctrl = SLTU;
                    default: alu_ctrl = ADD;
                endcase
            end

            // R-type
            2'b10: begin
                case(funct3)
                    3'b000:
                        alu_ctrl = (funct7 == 7'b0100000) ? SUB : ADD;

                    3'b001: alu_ctrl = SLL;
                    3'b010: alu_ctrl = SLT;
                    3'b011: alu_ctrl = SLTU;
                    3'b100: alu_ctrl = XOR_;

                    3'b101:
                        alu_ctrl = (funct7 == 7'b0100000) ? SRA : SRL;

                    3'b110: alu_ctrl = OR_;
                    3'b111: alu_ctrl = AND_;

                    default: alu_ctrl = ADD;
                endcase
            end

            // I-type
            2'b11: begin
                case(funct3)
                    3'b000: alu_ctrl = ADD;
                    3'b001: alu_ctrl = SLL;
                    3'b010: alu_ctrl = SLT;
                    3'b011: alu_ctrl = SLTU;
                    3'b100: alu_ctrl = XOR_;

                    3'b101:
                        alu_ctrl = (funct7 == 7'b0100000) ? SRA : SRL;

                    3'b110: alu_ctrl = OR_;
                    3'b111: alu_ctrl = AND_;

                    default: alu_ctrl = ADD;
                endcase
            end

            default: alu_ctrl = ADD;

        endcase
    end

endmodule
