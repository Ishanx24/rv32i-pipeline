// =============================================================
// tb_decoder.v — Testbench for the Instruction Decoder
// =============================================================

`timescale 1ns/1ps

module tb_decoder;

    reg  [31:0] instr;

    wire [3:0]  alu_op;
    wire        alu_src, reg_write, mem_read, mem_write, mem_to_reg, branch, jump;
    wire [4:0]  rs1, rs2, rd;
    wire [2:0]  funct3;
    wire [31:0] imm;

    decoder uut (
        .instr      (instr),
        .alu_op     (alu_op),
        .alu_src    (alu_src),
        .reg_write  (reg_write),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .mem_to_reg (mem_to_reg),
        .branch     (branch),
        .jump       (jump),
        .rs1        (rs1),
        .rs2        (rs2),
        .rd         (rd),
        .funct3     (funct3),
        .imm        (imm)
    );

    task check_signals;
        input [63:0] name;
        input exp_reg_write, exp_mem_read, exp_mem_write, exp_mem_to_reg;
        input exp_branch, exp_jump, exp_alu_src;
        input [3:0] exp_alu_op;
        begin
            #10;
            if (reg_write  === exp_reg_write  &&
                mem_read   === exp_mem_read   &&
                mem_write  === exp_mem_write  &&
                mem_to_reg === exp_mem_to_reg &&
                branch     === exp_branch     &&
                jump       === exp_jump       &&
                alu_src    === exp_alu_src    &&
                alu_op     === exp_alu_op)
                $display("  PASS: %s", name);
            else begin
                $display("  FAIL: %s", name);
                $display("        reg_write=%b mem_read=%b mem_write=%b mem_to_reg=%b",
                          reg_write, mem_read, mem_write, mem_to_reg);
                $display("        branch=%b jump=%b alu_src=%b alu_op=%b",
                          branch, jump, alu_src, alu_op);
            end
        end
    endtask

    initial begin
        $dumpfile("sim/decoder.vcd");
        $dumpvars(0, tb_decoder);

        $display("=== Decoder Tests ===");

        // ADD x3, x1, x2
        // opcode=0110011 rd=00011 funct3=000 rs1=00001 rs2=00010 funct7=0000000
        $display("\n[R-type]");
        instr = 32'b0000000_00010_00001_000_00011_0110011;
        check_signals("ADD x3,x1,x2",
            1,0,0,0, 0,0,0, 4'b0000);

        // SUB x3, x1, x2
        instr = 32'b0100000_00010_00001_000_00011_0110011;
        check_signals("SUB x3,x1,x2",
            1,0,0,0, 0,0,0, 4'b0001);

        // ADDI x1, x0, 10   (imm=10)
        $display("\n[I-type]");
        instr = 32'b000000000010_00000_000_00001_0010011;
        check_signals("ADDI x1,x0,10",
            1,0,0,0, 0,0,1, 4'b0000);
        #1;
        if (imm === 32'd2)
            $display("  PASS: ADDI immediate = 2");
        else
            $display("  FAIL: ADDI immediate = %0d (expected 2)", imm);

        // LW x1, 4(x2)
        $display("\n[Load]");
        instr = 32'b000000000100_00010_010_00001_0000011;
        check_signals("LW x1,4(x2)",
            1,1,0,1, 0,0,1, 4'b0000);
        #1;
        if (imm === 32'd4)
            $display("  PASS: LW immediate = 4");
        else
            $display("  FAIL: LW immediate = %0d (expected 4)", imm);

        // SW x2, 8(x1)   (store x2 at address x1+8)
        $display("\n[Store]");
        instr = 32'b0000000_00010_00001_010_01000_0100011;
        check_signals("SW x2,8(x1)",
            0,0,1,0, 0,0,1, 4'b0000);
        #1;
        if (imm === 32'd8)
            $display("  PASS: SW immediate = 8");
        else
            $display("  FAIL: SW immediate = %0d (expected 8)", imm);

        // BEQ x1, x2, offset
        $display("\n[Branch]");
        instr = 32'b0000000_00010_00001_000_00000_1100011;
        check_signals("BEQ x1,x2",
            0,0,0,0, 1,0,0, 4'b0001);

        // LUI x1, 0xDEAD
        $display("\n[LUI]");
        instr = 32'b11011110101011010000_00001_0110111;
        check_signals("LUI x1,0xDEAD",
            1,0,0,0, 0,0,1, 4'b1010);
        #1;
        if (imm === 32'hDEAD0000)
            $display("  PASS: LUI immediate = 0xDEAD0000");
        else
            $display("  FAIL: LUI immediate = 0x%08h", imm);

        // JAL x1, offset
        $display("\n[JAL]");
        instr = 32'b00000000000000000001_00001_1101111;
        check_signals("JAL x1",
            1,0,0,0, 0,1,0, 4'b0000);

        $display("\n=== Decoder tests done ===");
        #10 $finish;
    end

endmodule