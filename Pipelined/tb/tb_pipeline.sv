
`timescale 1ns/1ps

module tb_pipeline;

    logic clk = 0;
    logic reset = 1;

    int errors = 0;

    always #5 clk = ~clk;

    pipelined_core dut (
        .clk(clk),
        .reset(reset)
    );

    task automatic check_reg(
        input int reg_addr,
        input logic [31:0] expected
    );

        if (dut.registers.registers[reg_addr]
            !== expected) begin

            $display(
                "FAIL: x%0d expected=%0d actual=%0d",
                reg_addr,
                expected,
                dut.registers.registers[reg_addr]
            );

            errors++;

        end

    endtask

    initial begin

        $dumpfile("pipeline.vcd");
        $dumpvars(0, tb_pipeline);

        // Reset processor
        repeat (2) @(negedge clk);
        reset = 0;

        // Execute and monitor nine cycles
        for (int cycle = 1; cycle <= 9; cycle++) begin

            @(posedge clk);
            #1;

            $display(
                "Cycle %0d: x1=%0d x2=%0d x3=%0d x4=%0d x5=%0d",
                cycle,
                dut.registers.registers[1],
                dut.registers.registers[2],
                dut.registers.registers[3],
                dut.registers.registers[4],
                dut.registers.registers[5]
            );

            // Check x0
            check_reg(0, 32'd0);

            // Check exact writeback timing
            for (int r = 1; r <= 5; r++) begin

                if (cycle >= r + 4)
                    check_reg(r, r * 5);
                else
                    check_reg(r, 32'd0);

            end

        end

        $display("\n--- FINAL REGISTER TESTS ---");

        check_reg(1, 32'd5);
        check_reg(2, 32'd10);
        check_reg(3, 32'd15);
        check_reg(4, 32'd20);
        check_reg(5, 32'd25);

        if (errors == 0)
            $display("ALL PIPELINE TESTS PASSED");
        else
            $fatal(1, "%0d PIPELINE TESTS FAILED",
                   errors);

        $finish;

    end

endmodule
