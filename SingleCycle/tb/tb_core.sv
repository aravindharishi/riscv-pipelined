`timescale 1ns/1ps


module tb_core;

logic clk = 0;
logic reset = 1;

always #5 clk = ~clk;

riscv_core dut (
.clk(clk),
.reset(reset)
);

initial begin

// Generate waveform file
$dumpfile("core.vcd");
$dumpvars(0, tb_core);

// Reset CPU
repeat (2) @(negedge clk);
reset = 0;

// Execute the loop
repeat (18) @(posedge clk);
#1;

if (dut.registers.registers[1] !== 32'd0)
$fatal(1, "x1 FAIL");

if (dut.registers.registers[2] !== 32'd15)
$fatal(1, "x2 FAIL");

if (dut.registers.registers[3] !== 32'd15)
$fatal(1, "x3 FAIL");

if (dut.pc !== 32'd24)
$fatal(1, "PC FAIL");

$display("x1 = 0: PASS");
$display("x2 = 15: PASS");
$display("x3 = 15: PASS");
$display("PC = 24: PASS");

$display("LOOP EXECUTION PASSED");

$finish;

end

endmodule
