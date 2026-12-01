
`timescale 1ns/1ps

module tb_branch_unit;

    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [2:0] funct3;
    logic branch;
    logic branch_taken;

    int errors = 0;

    branch_unit dut (
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .funct3(funct3),
        .branch(branch),
        .branch_taken(branch_taken)
    );

    task automatic check_branch(
        input string name,
        input logic [31:0] a,
        input logic [31:0] b,
        input logic [2:0] f3,
        input logic enable,
        input logic expected
    );

        rs1_data = a;
        rs2_data = b;
        funct3   = f3;
        branch   = enable;

        #10;

        if (branch_taken === expected)
            $display("%s: PASS", name);
        else begin
            $display("%s: FAIL", name);
            errors++;
        end

    endtask

    initial begin

        check_branch("BEQ TAKEN",
                     5, 5, 3'b000, 1, 1);

        check_branch("BEQ NOT TAKEN",
                     5, 10, 3'b000, 1, 0);

        check_branch("BNE TAKEN",
                     5, 10, 3'b001, 1, 1);

        check_branch("BLT SIGNED",
                     32'hFFFFFFFF, 1, 3'b100, 1, 1);

        check_branch("BGE SIGNED",
                     32'hFFFFFFFF, 1, 3'b101, 1, 0);

        check_branch("BLTU UNSIGNED",
                     32'hFFFFFFFF, 1, 3'b110, 1, 0);

        check_branch("BGEU UNSIGNED",
                     32'hFFFFFFFF, 1, 3'b111, 1, 1);

        check_branch("BRANCH DISABLED",
                     5, 5, 3'b000, 0, 0);

        check_branch("INVALID FUNCT3",
                     5, 5, 3'b010, 1, 0);

        if (errors == 0)
            $display("ALL BRANCH TESTS PASSED");
        else
            $fatal(1, "%0d TESTS FAILED", errors);

        $finish;

    end

endmodule
