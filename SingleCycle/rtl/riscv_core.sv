
module riscv_core (
    input logic clk,
    input logic reset
);

    logic [31:0] pc;

    logic [31:0] instr_mem [0:255];
    logic [31:0] instruction;

    logic [6:0] opcode;
    logic [4:0] rd;
    logic [2:0] funct3;
    logic [4:0] rs1, rs2;
    logic [6:0] funct7;

    logic [31:0] rs1_data, rs2_data;
    logic [31:0] immediate;
    logic [31:0] alu_operand_b;
    logic [31:0] alu_result;

    logic reg_write;
    logic alu_src;
    logic [3:0] alu_control;
    logic valid_instr;

    logic mem_read;
    logic mem_write;
    logic mem_to_reg;

    logic [31:0] memory_read_data;
    logic [31:0] writeback_data;

    logic branch;
    logic branch_taken;
    logic jump;
    logic jump_reg;

    logic [31:0] pc_next;
    logic [31:0] pc_plus4;
    logic [31:0] branch_target;
    logic [31:0] jalr_target;

    initial begin
        $readmemh("programs/test.hex", instr_mem);
    end

    // Fetch instruction using byte-addressed PC
    assign instruction = instr_mem[pc[9:2]];

    always_ff @(posedge clk) begin
        if (reset)
            pc <= 32'd0;
        else
            pc <= pc_next;
    end

    instruction_decoder decoder (
        .instruction(instruction),
        .opcode(opcode),
        .rd(rd),
        .funct3(funct3),
        .rs1(rs1),
        .rs2(rs2),
        .funct7(funct7)
    );

    immediate_gen imm_gen (
        .instruction(instruction),
        .immediate(immediate)
    );

    
    control_unit control (
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),

        .reg_write(reg_write),
        .alu_src(alu_src),
        .alu_control(alu_control),
        .valid_instr(valid_instr),

        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),

        .branch(branch),
        .jump(jump),
        .jump_reg(jump_reg)
    );


    regfile registers (
        .clk(clk),
        .reset(reset),
        .rs1_addr(rs1),
        .rs2_addr(rs2),
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .rd_addr(rd),
        .rd_data(writeback_data),
        .reg_write(reg_write && !reset)
    );

    assign alu_operand_b = alu_src? immediate : rs2_data;

    alu execute_alu (
        .operand_a(rs1_data),
        .operand_b(alu_operand_b),
        .alu_control(alu_control),
        .result(alu_result)
    );

    branch_unit branch_compare (
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .funct3(funct3),
        .branch(branch),
        .branch_taken(branch_taken)
    );

    data_memory dmem (
        .clk(clk),
        .reset(reset),

        .mem_write(mem_write && !reset),
        .mem_read(mem_read),

        .address(alu_result),
        .write_data(rs2_data),

        .read_data(memory_read_data)
    );

    assign pc_plus4      = pc + 32'd4;
    assign branch_target = pc + immediate;
    assign jalr_target   = alu_result & 32'hFFFFFFFE;

    always_comb begin

        if (jump)
            writeback_data = pc_plus4;

        else if (mem_to_reg)
            writeback_data = memory_read_data;

        else
            writeback_data = alu_result;

    end

    always_comb begin

        pc_next = pc_plus4;

        if (jump && jump_reg)
            pc_next = jalr_target;

        else if (jump || branch_taken)
            pc_next = branch_target;

    end


endmodule
