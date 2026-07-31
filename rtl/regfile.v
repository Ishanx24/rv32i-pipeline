// =============================================================
// regfile.v — 32x32-bit Register File for RV32I
// =============================================================
// Two read ports  (rs1, rs2) — combinational, instant.
// One write port  (rd)       — clocked, on rising edge.
// x0 is hardwired to 0: writes to it are silently ignored.
// =============================================================

`timescale 1ns/1ps

module regfile (
    input        clk,
    input        rst_n,

    // Read Port 1 (for rs1)
    input  [4:0]  rs1_addr,
    output [31:0] rs1_data,

    // Read Port 2 (for rs2)
    input  [4:0]  rs2_addr,
    output [31:0] rs2_data,

    // Write Port (from WB stage)
    input  [4:0]  rd_addr,
    input  [31:0] rd_data,
    input         rd_we
);

    // 32 registers, each 32 bits wide
    reg [31:0] regs [0:31];

    integer i;

    // WRITE — happens on rising clock edge
    always @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'b0;
        end else begin
            // Only write if write-enable is high AND destination is not x0
            if (rd_we && (rd_addr != 5'b0))
                regs[rd_addr] <= rd_data;
        end
    end

    // READ — combinational (instant), x0 always returns 0
    assign rs1_data = (rs1_addr == 5'b0) ? 32'b0 : regs[rs1_addr];
    assign rs2_data = (rs2_addr == 5'b0) ? 32'b0 : regs[rs2_addr];

endmodule