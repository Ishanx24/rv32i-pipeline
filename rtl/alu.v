// =============================================================
// alu.v — Arithmetic Logic Unit for RV32I
// =============================================================
// Purely combinational — no clock, output updates instantly.
// Takes two 32-bit operands and a 4-bit operation code.
// Outputs a 32-bit result and a zero flag.
// =============================================================

`timescale 1ns/1ps

module alu (
    input  [31:0] A,          // operand 1 (always a register value)
    input  [31:0] B,          // operand 2 (register value OR immediate)
    input  [3:0]  alu_op,     // operation code from decoder
    output reg [31:0] result, // computed result
    output        zero        // 1 if result == 0 (used by branch instructions)
);

    // zero flag — true when result is all zeros
    // used by BEQ (branch if equal): if A-B == 0 then A == B
    assign zero = (result == 32'b0);

    // $signed() tells Verilog to treat the bits as a signed
    // (two's complement) number instead of unsigned.
    // Needed for SLT and SRA which care about the sign bit.

    always @(*) begin           // combinational: re-evaluate whenever inputs change
        case (alu_op)
            4'b0000: result = A + B;                          // ADD
            4'b0001: result = A - B;                          // SUB
            4'b0010: result = A & B;                          // AND
            4'b0011: result = A | B;                          // OR
            4'b0100: result = A ^ B;                          // XOR
            4'b0101: result = A << B[4:0];                    // SLL  (shift left logical)
            4'b0110: result = A >> B[4:0];                    // SRL  (shift right logical)
            4'b0111: result = $signed(A) >>> B[4:0];          // SRA  (shift right arithmetic)
            4'b1000: result = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;  // SLT
            4'b1001: result = (A < B) ? 32'd1 : 32'd0;       // SLTU (unsigned)
            4'b1010: result = B;                              // LUI  (pass B through)
            default: result = 32'b0;                          // undefined op → 0
        endcase
    end

endmodule