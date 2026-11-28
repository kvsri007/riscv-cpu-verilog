
`include "pc.v"
`include "instr_mem.v"
`include "main_decoder.v"
`include "register.v"
`include "imm_gen.v"
`include "alu.v"
`include "alu_control.v"
`include "data_mem.v"

module cpu(
    input clk,
    input reset
);

    // --------------------------------
    // FETCH STAGE
    // --------------------------------

    wire [31:0] pc;
    wire [31:0] next_pc;
    wire [31:0] instruction;

    wire [31:0] pc_plus4;
    wire [31:0] branch_target;

    assign pc_plus4 = pc + 4;

    pc pc_unit(
        .clk(clk),
        .reset(reset),
        .next_pc(next_pc),
        .pc(pc)
    );

    instr_mem imem(
        .addr(pc),
        .instruction(instruction)
    );


    // --------------------------------
    // CONTROL UNIT
    // --------------------------------

    wire Branch;
    wire MemRead;
    wire MemtoReg;
    wire [1:0] ALUOp;
    wire MemWrite;
    wire ALUSrc;
    wire RegWrite;

    main_decoder md(
        .op(instruction[6:0]),
        .Branch(Branch),
        .MemRead(MemRead),
        .MemtoReg(MemtoReg),
        .ALUOp(ALUOp),
        .MemWrite(MemWrite),
        .ALUSrc(ALUSrc),
        .RegWrite(RegWrite)
    );


    // --------------------------------
    // REGISTER FILE
    // --------------------------------

    wire [31:0] read_data1;
    wire [31:0] read_data2;
    wire [31:0] write_back_data;

    register_file rf(
        .clk(clk),
        .RegWrite(RegWrite),
        .rs1(instruction[19:15]),
        .rs2(instruction[24:20]),
        .rd(instruction[11:7]),
        .write_data(write_back_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );


    // --------------------------------
    // IMMEDIATE GENERATOR
    // --------------------------------

    wire [31:0] immediate;

    imm_gen ig(
        .instruction(instruction),
        .immediate(immediate)
    );


    // --------------------------------
    // ALU CONTROL
    // --------------------------------

    wire [3:0] alu_ctrl;

    alu_control ac(
        .ALUOp(ALUOp),
        .funct3(instruction[14:12]),
        .funct7(instruction[31:25]),
        .alu_ctrl(alu_ctrl)
    );


    // --------------------------------
    // ALU INPUT MULTIPLEXER
    // --------------------------------

    wire [31:0] alu_input2;

    assign alu_input2 = ALUSrc ? immediate : read_data2;


    // --------------------------------
    // ALU
    // --------------------------------

    wire [31:0] alu_result;
    wire zero;

    alu alu_unit(
        .a(read_data1),
        .b(alu_input2),
        .alu_ctrl(alu_ctrl),
        .result(alu_result),
        .zero(zero)
    );


    // --------------------------------
    // DATA MEMORY
    // --------------------------------

    wire [31:0] memory_read_data;

    data_mem dmem(
        .clk(clk),
        .mem_write(MemWrite),
        .mem_read(MemRead),
        .funct3(instruction[14:12]),
        .address(alu_result),
        .write_data(read_data2),
        .read_data(memory_read_data)
    );


    // --------------------------------
    // WRITE-BACK MULTIPLEXER
    // --------------------------------

    assign write_back_data =
        MemtoReg ? memory_read_data : alu_result;


    // --------------------------------
    // BRANCH CONTROL
    // --------------------------------

    reg branch_taken;

    always @(*) begin

        branch_taken = 0;

        if(Branch) begin

            case(instruction[14:12])

                // BEQ
                3'b000:
                    branch_taken = zero;

                // BNE
                3'b001:
                    branch_taken = !zero;

                // BLT
                3'b100:
                    branch_taken = alu_result[0];

                // BGE
                3'b101:
                    branch_taken = !alu_result[0];

                // BLTU
                3'b110:
                    branch_taken = alu_result[0];

                // BGEU
                3'b111:
                    branch_taken = !alu_result[0];

                default:
                    branch_taken = 0;

            endcase
        end
    end


    // --------------------------------
    // NEXT PC
    // --------------------------------

    assign branch_target = pc + immediate;

    assign next_pc =
        branch_taken ? branch_target : pc_plus4;

endmodule
