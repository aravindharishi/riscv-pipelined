
`timescale 1ns/1ps

module tb_data_memory;

    logic clk = 0;
    logic reset = 1;

    logic mem_write;
    logic mem_read;

    logic [31:0] address;
    logic [31:0] write_data;
    logic [31:0] read_data;

    int errors = 0;

    always #5 clk = ~clk;

    data_memory dut (
        .clk(clk),
        .reset(reset),
        .mem_write(mem_write),
        .mem_read(mem_read),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    initial begin
        mem_write = 0;
        mem_read = 0;
        address = 0;
        write_data = 0;

        repeat (2) @(negedge clk);
        reset = 0;

        // Store 42 at byte address 100
        address = 100;
        write_data = 42;
        mem_write = 1;

        @(posedge clk);
        #1;

        mem_write = 0;
        mem_read = 1;

        #1;

        if (read_data === 32'd42)
            $display("MEMORY WRITE/READ: PASS");
        else begin
            $display("MEMORY WRITE/READ: FAIL");
            errors++;
        end

        // Disable reads
        mem_read = 0;
        #1;

        if (read_data === 32'd0)
            $display("READ DISABLE: PASS");
        else begin
            $display("READ DISABLE: FAIL");
            errors++;
        end

        if (errors == 0)
            $display("ALL MEMORY TESTS PASSED");
        else
            $fatal(1, "%0d TESTS FAILED", errors);

        $finish;
    end

endmodule
