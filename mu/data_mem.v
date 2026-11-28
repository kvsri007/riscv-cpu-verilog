
module data_mem(
    input clk,
    input mem_write,
    input mem_read,
    input [2:0] funct3,
    input [31:0] address,
    input [31:0] write_data,
    output reg [31:0] read_data
);

    reg [7:0] data_mem [0:1023];
    integer i;

    initial begin
        for(i = 0; i < 1024; i = i + 1)
            data_mem[i] = 8'b0;
    end

    // STORE OPERATIONS
    always @(posedge clk) begin
        if(mem_write) begin

            case(funct3)

                // SB: Store Byte
                3'b000: begin
                    if(address < 1024)
                        data_mem[address] <= write_data[7:0];
                end

                // SW: Store Word
                3'b010: begin
                    if(address <= 1020 && address[1:0] == 0) begin
                        data_mem[address]   <= write_data[7:0];
                        data_mem[address+1] <= write_data[15:8];
                        data_mem[address+2] <= write_data[23:16];
                        data_mem[address+3] <= write_data[31:24];
                    end
                end

                default: begin
                end

            endcase
        end
    end

    // LOAD OPERATIONS
    always @(*) begin

        read_data = 32'b0;

        if(mem_read) begin

            case(funct3)

                // LB: Load signed byte
                3'b000: begin
                    if(address < 1024)
                        read_data = {{24{data_mem[address][7]}},
                                     data_mem[address]};
                end

                // LW: Load word
                3'b010: begin
                    if(address <= 1020 && address[1:0] == 0)
                        read_data = {
                            data_mem[address+3],
                            data_mem[address+2],
                            data_mem[address+1],
                            data_mem[address]
                        };
                end

                // LBU: Load unsigned byte
                3'b100: begin
                    if(address < 1024)
                        read_data = {24'b0, data_mem[address]};
                end

                default: begin
                    read_data = 32'b0;
                end

            endcase
        end
    end

endmodule
