// =============================================================
// tb_core.v — Testbench for the complete RV32I pipeline core
// =============================================================
// Test program (in machine code):
//   addi x1, x0, 10    // x1 = 10
//   addi x2, x0, 20    // x2 = 20
//   add  x3, x1, x2    // x3 = 30  (tests forwarding)
//   sw   x3, 0(x0)     // mem[0] = 30
//   lw   x4, 0(x0)     // x4 = 30  (tests load)
//   addi x5, x4, 5     // x5 = 35  (tests load-use hazard stall)
//   nop / nop / nop    // drain pipeline
// =============================================================

`timescale 1ns/1ps

module tb_core;

    reg clk, rst_n;

    core uut (
        .clk   (clk),
        .rst_n (rst_n)
    );

    // Clock: 10ns period
    initial clk = 0;
    always #5 clk = ~clk;

    // Load program into memory at start of simulation
    initial begin
        // ADDI x1, x0, 10  →  000000000010_00000_000_00001_0010011
        uut.mem[0] = 32'b000000001010_00000_000_00001_0010011;
        // ADDI x2, x0, 20  →  000000010100_00000_000_00010_0010011
        uut.mem[1] = 32'b000000010100_00000_000_00010_0010011;
        // ADD x3, x1, x2   →  0000000_00010_00001_000_00011_0110011
        uut.mem[2] = 32'b0000000_00010_00001_000_00011_0110011;
        // SW x3, 0(x0)     →  0000000_00011_00000_010_00000_0100011
        uut.mem[3] = 32'b0000000_00011_00000_010_00000_0100011;
        // LW x4, 0(x0)     →  000000000000_00000_010_00100_0000011
        uut.mem[4] = 32'b000000000000_00000_010_00100_0000011;
        // ADDI x5, x4, 5   →  000000000101_00100_000_00101_0010011
        uut.mem[5] = 32'b000000000101_00100_000_00101_0010011;
        // NOP (addi x0,x0,0) x4
        uut.mem[6]  = 32'h00000013;
        uut.mem[7]  = 32'h00000013;
        uut.mem[8]  = 32'h00000013;
        uut.mem[9]  = 32'h00000013;
    end

    initial begin
        $dumpfile("sim/core.vcd");
        $dumpvars(0, tb_core);

        $display("=== RV32I Core Tests ===");
        $display("Program:");
        $display("  addi x1, x0, 10");
        $display("  addi x2, x0, 20");
        $display("  add  x3, x1, x2   (forwarding test)");
        $display("  sw   x3, 0(x0)");
        $display("  lw   x4, 0(x0)");
        $display("  addi x5, x4, 5    (load-use hazard test)");

        // Reset
        rst_n = 0;
        repeat(3) @(posedge clk);
        rst_n = 1;

        // Run enough cycles for all instructions to complete
        repeat(20) @(posedge clk);

        $display("\n=== Register Results ===");
        $display("x1 = %0d (expected 10)", uut.u_regfile.regs[1]);
        $display("x2 = %0d (expected 20)", uut.u_regfile.regs[2]);
        $display("x3 = %0d (expected 30)", uut.u_regfile.regs[3]);
        $display("x4 = %0d (expected 30)", uut.u_regfile.regs[4]);
        $display("x5 = %0d (expected 35)", uut.u_regfile.regs[5]);

        $display("\n=== Pass/Fail ===");
        if (uut.u_regfile.regs[1] === 32'd10)
            $display("  PASS: x1 = 10");
        else
            $display("  FAIL: x1 = %0d", uut.u_regfile.regs[1]);

        if (uut.u_regfile.regs[2] === 32'd20)
            $display("  PASS: x2 = 20");
        else
            $display("  FAIL: x2 = %0d", uut.u_regfile.regs[2]);

        if (uut.u_regfile.regs[3] === 32'd30)
            $display("  PASS: x3 = 30  (forwarding worked)");
        else
            $display("  FAIL: x3 = %0d (forwarding may have failed)", uut.u_regfile.regs[3]);

        if (uut.u_regfile.regs[4] === 32'd30)
            $display("  PASS: x4 = 30  (load worked)");
        else
            $display("  FAIL: x4 = %0d (load may have failed)", uut.u_regfile.regs[4]);

        if (uut.u_regfile.regs[5] === 32'd35)
            $display("  PASS: x5 = 35  (load-use hazard handled)");
        else
            $display("  FAIL: x5 = %0d (load-use hazard may have failed)", uut.u_regfile.regs[5]);

        $display("\n=== Core test done ===");
        $finish;
    end

endmodule