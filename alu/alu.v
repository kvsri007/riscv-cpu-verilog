`include "brent_kung.v"
module alu(
    input  [31:0] a,
    input  [31:0] b,
    input  [3:0]  alu_ctrl,
    output reg [31:0] result,
    output        zero
);

    // Operation codes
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

    wire subtract;
    wire [31:0] b_modified;
    wire [31:0] arithmetic_result;
    wire carry_out;

    assign subtract = (alu_ctrl == SUB);

    // For subtraction, invert B.
    assign b_modified = b ^ {32{subtract}};

    // Brent-Kung adder
    brent_kung_adder BK(
        .a(a),
        .b(b_modified),
        .cin(subtract),
        .sum(arithmetic_result),
        .cout(carry_out)
    );

    always @(*) begin

        case (alu_ctrl)

            ADD:
                result = arithmetic_result;

            SUB:
                result = arithmetic_result;

            AND_:
                result = a & b;

            OR_:
                result = a | b;

            XOR_:
                result = a ^ b;

            SLL:
                result = a << b[4:0];

            SRL:
                result = a >> b[4:0];

            SRA:
                result = $signed(a) >>> b[4:0];

            SLT:
                result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;

            SLTU:
                result = (a < b) ? 32'd1 : 32'd0;

            default:
                result = 32'b0;

        endcase

    end

    assign zero = (result == 32'b0);

endmodule