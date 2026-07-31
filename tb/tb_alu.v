// =============================================================
// tb_alu.v — Testbench for the ALU
// =============================================================

`timescale 1ns/1ps

module tb_alu;

    reg  [31:0] A, B;
    reg  [3:0]  alu_op;
    wire [31:0] result;
    wire        zero;

    // Connect to ALU
    alu uut (
        .A      (A),
        .B      (B),
        .alu_op (alu_op),
        .result (result),
        .zero   (zero)
    );

    // Helper task: run one test and print PASS or FAIL
    task check;
        input [31:0] a_in, b_in;
        input [3:0]  op;
        input [31:0] expected;
        input [63:0] name;
        begin
            A      = a_in;
            B      = b_in;
            alu_op = op;
            #10;   // wait for combinational logic to settle
            if (result === expected)
                $display("  PASS: %s = %0d", name, result);
            else
                $display("  FAIL: %s expected %0d got %0d", name, expected, result);
        end
    endtask

    initial begin
        $dumpfile("sim/alu.vcd");
        $dumpvars(0, tb_alu);

        $display("=== ALU Tests ===");

        // ADD
        $display("\n[Arithmetic]");
        check(32'd10,  32'd20,  4'b0000, 32'd30,  "ADD  10+20 ");
        check(32'd100, 32'd55,  4'b0001, 32'd45,  "SUB  100-55");
        check(32'd0,   32'd0,   4'b0001, 32'd0,   "SUB  0-0   ");

        // Bitwise
        $display("\n[Bitwise]");
        check(32'hFF00FF00, 32'h0F0F0F0F, 4'b0010, 32'h0F000F00, "AND        ");
        check(32'hFF00FF00, 32'h0F0F0F0F, 4'b0011, 32'hFF0FFF0F, "OR         ");
        check(32'hFF00FF00, 32'h0F0F0F0F, 4'b0100, 32'hF00FF00F, "XOR        ");

        // Shifts
        $display("\n[Shifts]");
        check(32'd1,  32'd4,  4'b0101, 32'd16,         "SLL  1<<4  ");
        check(32'd16, 32'd2,  4'b0110, 32'd4,           "SRL  16>>2 ");
        // SRA: arithmetic shift preserves sign bit
        // -8 in binary is 32'hFFFFFFF8, shift right 1 should give -4 (32'hFFFFFFFC)
        check(32'hFFFFFFF8, 32'd1, 4'b0111, 32'hFFFFFFFC, "SRA -8>>>1 ");

        // Comparisons
        $display("\n[Comparisons]");
        check(32'd5,  32'd10, 4'b1000, 32'd1, "SLT  5<10  "); // 5 < 10 → 1
        check(32'd10, 32'd5,  4'b1000, 32'd0, "SLT  10<5  "); // 10 < 5 → 0
        // Signed: -1 < 1 should be true
        check(32'hFFFFFFFF, 32'd1, 4'b1000, 32'd1, "SLT  -1<1  ");
        // Unsigned: 0xFFFFFFFF is a big positive number, so NOT less than 1
        check(32'hFFFFFFFF, 32'd1, 4'b1001, 32'd0, "SLTU -1<1  ");

        // LUI passthrough
        $display("\n[LUI passthrough]");
        check(32'd0, 32'hDEAD0000, 4'b1010, 32'hDEAD0000, "LUI        ");

        // Zero flag
        $display("\n[Zero flag]");
        A = 32'd5; B = 32'd5; alu_op = 4'b0001; #10;  // 5 - 5 = 0
        if (zero === 1)
            $display("  PASS: zero flag set when result is 0 (BEQ would branch)");
        else
            $display("  FAIL: zero flag not set");

        A = 32'd5; B = 32'd6; alu_op = 4'b0001; #10;  // 5 - 6 = -1
        if (zero === 0)
            $display("  PASS: zero flag clear when result is nonzero (BEQ would not branch)");
        else
            $display("  FAIL: zero flag wrongly set");

        $display("\n=== ALU tests done ===");
        #10 $finish;
    end

endmodule