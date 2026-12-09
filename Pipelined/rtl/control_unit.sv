

module control_unit (
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,

    output logic [1:0] alu_src_a

    output logic       reg_write,
    output logic       alu_src,
    output logic [3:0] alu_control,
    output logic       valid_instr,

    output logic       mem_read,
    output logic       mem_write,
    output logic       mem_to_reg,

    output logic branch,
    output logic jump,
    output logic jump_reg
);


    localparam logic [6:0] OP_REG = 7'b0110011;
    localparam logic [6:0] OP_IMM = 7'b0010011;

    localparam logic [3:0] ALU_ADD  = 4'b0000;
    localparam logic [3:0] ALU_SUB  = 4'b0001;
    localparam logic [3:0] ALU_AND  = 4'b0010;
    localparam logic [3:0] ALU_OR   = 4'b0011;
    localparam logic [3:0] ALU_XOR  = 4'b0100;
    localparam logic [3:0] ALU_SLL  = 4'b0101;
    localparam logic [3:0] ALU_SRL  = 4'b0110;
    localparam logic [3:0] ALU_SRA  = 4'b0111;
    localparam logic [3:0] ALU_SLT  = 4'b1000;
    localparam logic [3:0] ALU_SLTU = 4'b1001;

    always_comb begin
        reg_write   = 1'b0;
        alu_src     = 1'b0;
        alu_control = ALU_ADD;
        valid_instr = 1'b0;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        mem_to_reg = 1'b0;
        alu_src_a = 2'b00;

        case (opcode)

            // LUI
            7'b0110111: begin
                alu_src_a   = 2'b10;
                alu_src     = 1'b1;
                alu_control = ALU_ADD;
                valid_instr = 1'b1;
            end

            // AUIPC
            7'b0010111: begin
                alu_src_a   = 2'b01;
                alu_src     = 1'b1;
                alu_control = ALU_ADD;
                valid_instr = 1'b1;
            end

            // LW: Load
            7'b0000011: begin
                if (funct3 == 3'b010) begin
                    alu_src     = 1'b1;
                    alu_control = ALU_ADD;
                    mem_read    = 1'b1;
                    mem_to_reg  = 1'b1;
                    valid_instr = 1'b1;
                end
            end

            // SW: Store
            7'b0100011: begin
                if (funct3 == 3'b010) begin
                    alu_src     = 1'b1;
                    alu_control = ALU_ADD;
                    mem_write   = 1'b1;
                    valid_instr = 1'b1;
                end
            end

            OP_REG: begin
                alu_src = 1'b0;

                case (funct3)
                    3'b000: begin
                        if (funct7 == 7'b0000000) begin
                            alu_control = ALU_ADD;
                            valid_instr = 1'b1;
                        end
                        else if (funct7 == 7'b0100000) begin
                            alu_control = ALU_SUB;
                            valid_instr = 1'b1;
                        end
                    end

                    3'b111: begin
                        alu_control = ALU_AND;
                        valid_instr = (funct7 == 7'b0000000);
                    end

                    3'b110: begin
                        alu_control = ALU_OR;
                        valid_instr = (funct7 == 7'b0000000);
                    end

                    3'b100: begin
                        alu_control = ALU_XOR;
                        valid_instr = (funct7 == 7'b0000000);
                    end

                    3'b001: begin
                        alu_control = ALU_SLL;
                        valid_instr = (funct7 == 7'b0000000);
                    end

                    3'b101: begin
                        if (funct7 == 7'b0000000) begin
                            alu_control = ALU_SRL;
                            valid_instr = 1'b1;
                        end
                        else if (funct7 == 7'b0100000) begin
                            alu_control = ALU_SRA;
                            valid_instr = 1'b1;
                        end
                    end

                    3'b010: begin
                        alu_control = ALU_SLT;
                        valid_instr = (funct7 == 7'b0000000);
                    end

                    3'b011: begin
                        alu_control = ALU_SLTU;
                        valid_instr = (funct7 == 7'b0000000);
                    end

                    default: ;
                endcase
            end

            // Register-immediate instructions
            OP_IMM: begin
                alu_src = 1'b1;

                case (funct3)
                    3'b000: begin
                        alu_control = ALU_ADD;
                        valid_instr = 1'b1;
                    end

                    3'b111: begin
                        alu_control = ALU_AND;
                        valid_instr = 1'b1;
                    end

                    3'b110: begin
                        alu_control = ALU_OR;
                        valid_instr = 1'b1;
                    end

                    3'b100: begin
                        alu_control = ALU_XOR;
                        valid_instr = 1'b1;
                    end

                    3'b010: begin
                        alu_control = ALU_SLT;
                        valid_instr = 1'b1;
                    end

                    3'b011: begin
                        alu_control = ALU_SLTU;
                        valid_instr = 1'b1;
                    end

                    3'b001: begin
                        alu_control = ALU_SLL;
                        valid_instr = (funct7 == 7'b0000000);
                    end

                    3'b101: begin
                        if (funct7 == 7'b0000000) begin
                            alu_control = ALU_SRL;
                            valid_instr = 1'b1;
                        end
                        else if (funct7 == 7'b0100000) begin
                            alu_control = ALU_SRA;
                            valid_instr = 1'b1;
                        end
                    end

                    default: ;
                endcase
            end


            // Conditional branches
            7'b1100011: begin
                case (funct3)
                    3'b000,
                    3'b001,
                    3'b100,
                    3'b101,
                    3'b110,
                    3'b111: begin
                        branch      = 1'b1;
                        valid_instr = 1'b1;
                    end

                    default: ;
                endcase
            end

            // JAL
            7'b1101111: begin
                jump        = 1'b1;
                valid_instr = 1'b1;
            end

            // JALR
            7'b1100111: begin
                if (funct3 == 3'b000) begin
                    jump        = 1'b1;
                    jump_reg    = 1'b1;
                    alu_src     = 1'b1;
                    alu_control = ALU_ADD;
                    valid_instr = 1'b1;
                end
            end


            default: ;
        endcase

        reg_write = valid_instr &&
            ((opcode == OP_REG) ||
             (opcode == OP_IMM) ||
             (opcode == 7'b0000011) ||
             (opcode == 7'b0110111) ||
             (opcode == 7'b0010111) ||
             jump);

    end

endmodule
