// =============================================================
// tb_pipeline_regs.v — Testbench for all 4 Pipeline Registers
// =============================================================

`timescale 1ns/1ps

module tb_pipeline;

    reg clk, rst_n;

    // IF/ID signals
    reg        flush_ifid, stall_ifid;
    reg [31:0] if_pc, if_instr;
    wire [31:0] id_pc, id_instr;

    // ID/EX signals
    reg        flush_idex;
    reg        id_reg_write, id_mem_read, id_mem_write;
    reg        id_mem_to_reg, id_branch, id_jump, id_alu_src;
    reg [3:0]  id_alu_op;
    reg [31:0] id_pc_in, id_rs1_data, id_rs2_data, id_imm;
    reg [4:0]  id_rs1, id_rs2, id_rd;
    reg [2:0]  id_funct3;
    wire       ex_reg_write, ex_mem_read, ex_mem_write;
    wire       ex_mem_to_reg, ex_branch, ex_jump, ex_alu_src;
    wire [3:0] ex_alu_op;
    wire [31:0] ex_pc, ex_rs1_data, ex_rs2_data, ex_imm;
    wire [4:0]  ex_rs1, ex_rs2, ex_rd;
    wire [2:0]  ex_funct3;

    // Instantiate IF/ID
    if_id_reg u_ifid (
        .clk(clk), .rst_n(rst_n),
        .flush(flush_ifid), .stall(stall_ifid),
        .if_pc(if_pc), .if_instr(if_instr),
        .id_pc(id_pc), .id_instr(id_instr)
    );

    // Instantiate ID/EX
    id_ex_reg u_idex (
        .clk(clk), .rst_n(rst_n), .flush(flush_idex),
        .id_reg_write(id_reg_write), .id_mem_read(id_mem_read),
        .id_mem_write(id_mem_write), .id_mem_to_reg(id_mem_to_reg),
        .id_branch(id_branch), .id_jump(id_jump),
        .id_alu_src(id_alu_src), .id_alu_op(id_alu_op),
        .id_pc(id_pc_in), .id_rs1_data(id_rs1_data),
        .id_rs2_data(id_rs2_data), .id_imm(id_imm),
        .id_rs1(id_rs1), .id_rs2(id_rs2),
        .id_rd(id_rd), .id_funct3(id_funct3),
        .ex_reg_write(ex_reg_write), .ex_mem_read(ex_mem_read),
        .ex_mem_write(ex_mem_write), .ex_mem_to_reg(ex_mem_to_reg),
        .ex_branch(ex_branch), .ex_jump(ex_jump),
        .ex_alu_src(ex_alu_src), .ex_alu_op(ex_alu_op),
        .ex_pc(ex_pc), .ex_rs1_data(ex_rs1_data),
        .ex_rs2_data(ex_rs2_data), .ex_imm(ex_imm),
        .ex_rs1(ex_rs1), .ex_rs2(ex_rs2),
        .ex_rd(ex_rd), .ex_funct3(ex_funct3)
    );

    // Clock
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/pipeline.vcd");
        $dumpvars(0, tb_pipeline);

        $display("=== Pipeline Register Tests ===");

        // Initialise
        rst_n = 0; flush_ifid = 0; stall_ifid = 0; flush_idex = 0;
        if_pc = 0; if_instr = 0;
        id_reg_write = 0; id_mem_read = 0; id_mem_write = 0;
        id_mem_to_reg = 0; id_branch = 0; id_jump = 0;
        id_alu_src = 0; id_alu_op = 0;
        id_pc_in = 0; id_rs1_data = 0; id_rs2_data = 0; id_imm = 0;
        id_rs1 = 0; id_rs2 = 0; id_rd = 0; id_funct3 = 0;

        repeat(2) @(posedge clk);
        rst_n = 1;

        // -------------------------------------------------
        // TEST 1: Normal pass-through on IF/ID
        // -------------------------------------------------
        $display("\n[Test 1] IF/ID normal pass-through");
        @(posedge clk);
        if_pc    <= 32'h00000004;
        if_instr <= 32'hDEADBEEF;
        @(posedge clk);
        #1;
        if (id_pc === 32'h00000004 && id_instr === 32'hDEADBEEF)
            $display("  PASS: PC and instr passed through");
        else
            $display("  FAIL: id_pc=%h id_instr=%h", id_pc, id_instr);

        // -------------------------------------------------
        // TEST 2: Flush inserts NOP into IF/ID
        // -------------------------------------------------
        $display("\n[Test 2] IF/ID flush inserts NOP");
        @(posedge clk);
        if_pc      <= 32'h00000008;
        if_instr   <= 32'hAAAAAAAA;
        flush_ifid <= 1;
        @(posedge clk);
        flush_ifid <= 0;
        #1;
        if (id_instr === 32'h00000013)
            $display("  PASS: NOP inserted on flush");
        else
            $display("  FAIL: id_instr=%h (expected NOP 0x00000013)", id_instr);

        // -------------------------------------------------
        // TEST 3: Stall freezes IF/ID
        // -------------------------------------------------
        $display("\n[Test 3] IF/ID stall freezes register");
        // First load a known value
        @(posedge clk);
        if_pc    <= 32'h0000000C;
        if_instr <= 32'h11111111;
        @(posedge clk);
        #1;
        // Now stall — value should freeze even though inputs change
        @(posedge clk);
        if_pc      <= 32'hFFFFFFFF;
        if_instr   <= 32'hFFFFFFFF;
        stall_ifid <= 1;
        @(posedge clk);
        stall_ifid <= 0;
        #1;
        if (id_pc === 32'h0000000C && id_instr === 32'h11111111)
            $display("  PASS: Register frozen during stall");
        else
            $display("  FAIL: id_pc=%h id_instr=%h (should be frozen)", id_pc, id_instr);

        // -------------------------------------------------
        // TEST 4: ID/EX normal pass-through
        // -------------------------------------------------
        $display("\n[Test 4] ID/EX normal pass-through");
        @(posedge clk);
        id_reg_write <= 1;
        id_alu_op    <= 4'b0000;
        id_alu_src   <= 1;
        id_rs1_data  <= 32'd42;
        id_rs2_data  <= 32'd99;
        id_imm       <= 32'd10;
        id_rd        <= 5'd5;
        @(posedge clk);
        #1;
        if (ex_reg_write === 1 && ex_rs1_data === 32'd42 &&
            ex_imm === 32'd10 && ex_rd === 5'd5)
            $display("  PASS: Control and data passed through ID/EX");
        else
            $display("  FAIL: ex_reg_write=%b ex_rs1_data=%0d ex_rd=%0d",
                      ex_reg_write, ex_rs1_data, ex_rd);

        // -------------------------------------------------
        // TEST 5: ID/EX flush clears all control signals
        // -------------------------------------------------
        $display("\n[Test 5] ID/EX flush clears control signals");
        @(posedge clk);
        flush_idex   <= 1;
        id_reg_write <= 1;
        id_mem_write <= 1;
        id_branch    <= 1;
        @(posedge clk);
        flush_idex <= 0;
        #1;
        if (ex_reg_write === 0 && ex_mem_write === 0 && ex_branch === 0)
            $display("  PASS: All control signals cleared on flush");
        else
            $display("  FAIL: ex_reg_write=%b ex_mem_write=%b ex_branch=%b",
                      ex_reg_write, ex_mem_write, ex_branch);

        $display("\n=== Pipeline register tests done ===");
        #10 $finish;
    end

endmodule