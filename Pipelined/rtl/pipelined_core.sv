
module pipelined_core (
    input logic clk,
    input logic reset
);

    // ====================================
    // INSTRUCTION FETCH STAGE
    // ====================================

    logic [31:0] pc;
    logic [31:0] instruction;

    logic [31:0] instr_mem [0:255];

    initial begin

    for (int i = 0; i < 256; i++)
        instr_mem[i] = 32'h00000013;

    $readmemh("programs/test.hex", instr_mem);

    end

    assign instruction = instr_mem[pc[9:2]];

    // Program counter
    always_ff @(posedge clk) begin
        if (reset)
            pc <= 32'd0;
        else
            pc <= pc + 32'd4;
    end

    // ====================================
    // IF/ID PIPELINE REGISTER
    // ====================================

    typedef struct packed {
        logic [31:0] pc;
        logic [31:0] instruction;
        logic        valid;
    } if_id_t;

    if_id_t if_id;

    always_ff @(posedge clk) begin

        if (reset) begin

            if_id <= '0;

        end
        else begin

            if_id.pc          <= pc;
            if_id.instruction <= instruction;
            if_id.valid       <= 1'b1;

        end

    end

    // ====================================
    // INSTRUCTION DECODE STAGE
    // ====================================

    logic [6:0] opcode;
    logic [4:0] rd;
    logic [2:0] funct3;
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [6:0] funct7;

    logic [31:0] immediate;

    instruction_decoder decoder (
        .instruction(if_id.instruction),
        .opcode(opcode),
        .rd(rd),
        .funct3(funct3),
        .rs1(rs1),
        .rs2(rs2),
        .funct7(funct7)
    );

    immediate_gen imm_gen (
        .instruction(if_id.instruction),
        .immediate(immediate)
    );


    // ====================================
    // ID/EX PIPELINE REGISTER
    // ====================================

    typedef struct packed {

        // Data signals
        logic [31:0] pc;
        logic [31:0] rs1_data;
        logic [31:0] rs2_data;
        logic [31:0] immediate;

        // Register addresses
        logic [4:0] rs1;
        logic [4:0] rs2;
        logic [4:0] rd;

        logic [2:0] funct3;

        // Execute control signals
        logic [3:0] alu_control;
        logic [1:0] alu_src_a;
        logic       alu_src;

        // Memory control signals
        logic mem_read;
        logic mem_write;

        // Writeback control signals
        logic reg_write;
        logic mem_to_reg;

        // Branch and jump control signals
        logic branch;
        logic jump;
        logic jump_reg;

        logic valid;

    } id_ex_t;

    id_ex_t id_ex;


    // ====================================
    // DECODE CONTROL SIGNALS
    // ====================================

    logic reg_write;
    logic alu_src;
    logic [1:0] alu_src_a;
    logic [3:0] alu_control;

    logic mem_read;
    logic mem_write;
    logic mem_to_reg;

    logic branch;
    logic jump;
    logic jump_reg;

    logic valid_instr;

    control_unit control (
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),

        .reg_write(reg_write),
        .alu_src(alu_src),
        .alu_src_a(alu_src_a),
        .alu_control(alu_control),

        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),

        .branch(branch),
        .jump(jump),
        .jump_reg(jump_reg),

        .valid_instr(valid_instr)
    );


    logic [31:0] rs1_data;
    logic [31:0] rs2_data;

    // Writeback stage signals
    logic [4:0]  wb_rd;
    logic [31:0] wb_data;
    logic        wb_reg_write;

    regfile registers (
        .clk(clk),
        .reset(reset),

        .rs1_addr(rs1),
        .rs2_addr(rs2),

        .rs1_data(rs1_data),
        .rs2_data(rs2_data),

        .rd_addr(wb_rd),
        .rd_data(wb_data),
        .reg_write(wb_reg_write)
    );


    always_ff @(posedge clk) begin

        if (reset) begin

            id_ex <= '0;

        end
        else begin

            // Data
            id_ex.pc        <= if_id.pc;
            id_ex.rs1_data  <= rs1_data;
            id_ex.rs2_data  <= rs2_data;
            id_ex.immediate <= immediate;

            // Register addresses
            id_ex.rs1 <= rs1;
            id_ex.rs2 <= rs2;
            id_ex.rd  <= rd;

            id_ex.funct3 <= funct3;

            // Execute control
            id_ex.alu_control <= alu_control;
            id_ex.alu_src_a   <= alu_src_a;
            id_ex.alu_src     <= alu_src;

            // Memory control
            id_ex.mem_read  <= mem_read;
            id_ex.mem_write <= mem_write;

            // Writeback control
            id_ex.reg_write  <= reg_write;
            id_ex.mem_to_reg <= mem_to_reg;

            // Branch control
            id_ex.branch   <= branch;
            id_ex.jump     <= jump;
            id_ex.jump_reg <= jump_reg;

            id_ex.valid <= if_id.valid &&
                           valid_instr;

        end

    end


    // ====================================
    // EXECUTE STAGE
    // ====================================

    logic [31:0] alu_operand_a;
    logic [31:0] alu_operand_b;
    logic [31:0] alu_result;

    // Operand A multiplexer
    always_comb begin

        case (id_ex.alu_src_a)

            2'b00:
                alu_operand_a = id_ex.rs1_data;

            2'b01:
                alu_operand_a = id_ex.pc;

            2'b10:
                alu_operand_a = 32'd0;

            default:
                alu_operand_a = 32'd0;

        endcase

    end

    // Operand B multiplexer
    assign alu_operand_b =
        id_ex.alu_src
        ? id_ex.immediate
        : id_ex.rs2_data;

    alu execute_alu (
        .operand_a(alu_operand_a),
        .operand_b(alu_operand_b),
        .alu_control(id_ex.alu_control),
        .result(alu_result)
    );


    // ====================================
    // EX/MEM PIPELINE REGISTER
    // ====================================

    typedef struct packed {

        logic [31:0] alu_result;
        logic [31:0] store_data;
        logic [31:0] pc_plus4;

        logic [4:0] rd;
        logic [2:0] funct3;

        logic mem_read;
        logic mem_write;

        logic reg_write;
        logic mem_to_reg;

        logic jump;
        logic valid;

    } ex_mem_t;

    ex_mem_t ex_mem;

    always_ff @(posedge clk) begin

        if (reset) begin

            ex_mem <= '0;

        end
        else begin

            ex_mem.alu_result <= alu_result;
            ex_mem.store_data <= id_ex.rs2_data;
            ex_mem.pc_plus4   <= id_ex.pc + 32'd4;

            ex_mem.rd     <= id_ex.rd;
            ex_mem.funct3 <= id_ex.funct3;

            ex_mem.mem_read  <= id_ex.mem_read;
            ex_mem.mem_write <= id_ex.mem_write;

            ex_mem.reg_write  <= id_ex.reg_write;
            ex_mem.mem_to_reg <= id_ex.mem_to_reg;

            ex_mem.jump  <= id_ex.jump;
            ex_mem.valid <= id_ex.valid;

        end

    end


    // ====================================
    // MEMORY ACCESS STAGE
    // ====================================

    logic [31:0] memory_read_data;

    data_memory dmem (
        .clk(clk),
        .reset(reset),

        .mem_write(ex_mem.mem_write &&
                   ex_mem.valid &&
                   !reset),

        .mem_read(ex_mem.mem_read &&
                  ex_mem.valid),

        .address(ex_mem.alu_result),
        .write_data(ex_mem.store_data),
        .funct3(ex_mem.funct3),

        .read_data(memory_read_data)
    );


    // ====================================
    // MEM/WB PIPELINE REGISTER
    // ====================================

    typedef struct packed {

        logic [31:0] alu_result;
        logic [31:0] memory_read_data;
        logic [31:0] pc_plus4;

        logic [4:0] rd;

        logic reg_write;
        logic mem_to_reg;

        logic jump;
        logic valid;

    } mem_wb_t;

    mem_wb_t mem_wb;

    always_ff @(posedge clk) begin

        if (reset) begin

            mem_wb <= '0;

        end
        else begin

            mem_wb.alu_result <= ex_mem.alu_result;

            mem_wb.memory_read_data <=
                memory_read_data;

            mem_wb.pc_plus4 <= ex_mem.pc_plus4;

            mem_wb.rd <= ex_mem.rd;

            mem_wb.reg_write  <= ex_mem.reg_write;
            mem_wb.mem_to_reg <= ex_mem.mem_to_reg;

            mem_wb.jump  <= ex_mem.jump;
            mem_wb.valid <= ex_mem.valid;

        end

    end


    // ====================================
    // WRITEBACK STAGE
    // ====================================

    always_comb begin

        if (mem_wb.jump)
            wb_data = mem_wb.pc_plus4;

        else if (mem_wb.mem_to_reg)
            wb_data = mem_wb.memory_read_data;

        else
            wb_data = mem_wb.alu_result;

    end

    assign wb_rd = mem_wb.rd;

    assign wb_reg_write =
        mem_wb.reg_write &&
        mem_wb.valid &&
        !reset;










endmodule