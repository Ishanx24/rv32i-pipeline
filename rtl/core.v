// =============================================================
// core.v — RV32I 5-Stage Pipelined Processor Core
// =============================================================
// Stages: IF → ID → EX → MEM → WB
// Includes: Forwarding Unit, Hazard Detection Unit
// =============================================================

`timescale 1ns/1ps

module core (
    input clk,
    input rst_n
);

// =============================================================
// MEMORY
// =============================================================
// Single unified memory: first half = instructions, second half = data
// 1024 words = 4096 bytes
    reg [31:0] mem [0:1023];

// Instruction read (combinational)
    wire [31:0] if_instr = mem[if_pc[11:2]];

// Data memory read (combinational)
    wire [31:0] mem_read_data = mem[mem_alu_result[11:2]];

// Data memory write (clocked)
    always @(posedge clk) begin
        if (mem_mem_write)
            mem[mem_alu_result[11:2]] <= mem_rs2_data;
    end

// =============================================================
// IF STAGE — Instruction Fetch
// =============================================================
    reg [31:0] if_pc;

    wire        branch_taken;
    wire [31:0] branch_target;
    wire        pc_stall;      // from hazard unit

    always @(posedge clk) begin
        if (!rst_n)
            if_pc <= 32'b0;
        else if (!pc_stall)
            if_pc <= branch_taken ? branch_target : if_pc + 4;
    end

// =============================================================
// IF/ID PIPELINE REGISTER
// =============================================================
    wire        if_id_flush;
    wire        if_id_stall;
    wire [31:0] id_pc;
    wire [31:0] id_instr;

    if_id_reg u_if_id (
        .clk      (clk),
        .rst_n    (rst_n),
        .flush    (if_id_flush),
        .stall    (if_id_stall),
        .if_pc    (if_pc),
        .if_instr (if_instr),
        .id_pc    (id_pc),
        .id_instr (id_instr)
    );

// =============================================================
// ID STAGE — Instruction Decode
// =============================================================
    wire [3:0]  id_alu_op;
    wire        id_alu_src;
    wire        id_reg_write;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_mem_to_reg;
    wire        id_branch;
    wire        id_jump;
    wire [4:0]  id_rs1, id_rs2, id_rd;
    wire [2:0]  id_funct3;
    wire [31:0] id_imm;

    decoder u_decoder (
        .instr      (id_instr),
        .alu_op     (id_alu_op),
        .alu_src    (id_alu_src),
        .reg_write  (id_reg_write),
        .mem_read   (id_mem_read),
        .mem_write  (id_mem_write),
        .mem_to_reg (id_mem_to_reg),
        .branch     (id_branch),
        .jump       (id_jump),
        .rs1        (id_rs1),
        .rs2        (id_rs2),
        .rd         (id_rd),
        .funct3     (id_funct3),
        .imm        (id_imm)
    );

// Register file — write port comes from WB stage
    wire        wb_reg_write;
    wire [4:0]  wb_rd;
    wire [31:0] wb_data;

    wire [31:0] id_rs1_data, id_rs2_data;

    regfile u_regfile (
        .clk      (clk),
        .rst_n    (rst_n),
        .rs1_addr (id_rs1),
        .rs1_data (id_rs1_data),
        .rs2_addr (id_rs2),
        .rs2_data (id_rs2_data),
        .rd_addr  (wb_rd),
        .rd_data  (wb_data),
        .rd_we    (wb_reg_write)
    );

// =============================================================
// ID/EX PIPELINE REGISTER
// =============================================================
    wire        id_ex_flush;

    wire        ex_reg_write_ctrl;
    wire        ex_mem_read;
    wire        ex_mem_write;
    wire        ex_mem_to_reg;
    wire        ex_branch;
    wire        ex_jump;
    wire        ex_alu_src;
    wire [3:0]  ex_alu_op;
    wire [31:0] ex_pc;
    wire [31:0] ex_rs1_data;
    wire [31:0] ex_rs2_data;
    wire [31:0] ex_imm;
    wire [4:0]  ex_rs1, ex_rs2, ex_rd;
    wire [2:0]  ex_funct3;

    id_ex_reg u_id_ex (
        .clk          (clk),
        .rst_n        (rst_n),
        .flush        (id_ex_flush),
        .id_reg_write (id_reg_write),
        .id_mem_read  (id_mem_read),
        .id_mem_write (id_mem_write),
        .id_mem_to_reg(id_mem_to_reg),
        .id_branch    (id_branch),
        .id_jump      (id_jump),
        .id_alu_src   (id_alu_src),
        .id_alu_op    (id_alu_op),
        .id_pc        (id_pc),
        .id_rs1_data  (id_rs1_data),
        .id_rs2_data  (id_rs2_data),
        .id_imm       (id_imm),
        .id_rs1       (id_rs1),
        .id_rs2       (id_rs2),
        .id_rd        (id_rd),
        .id_funct3    (id_funct3),
        .ex_reg_write (ex_reg_write_ctrl),
        .ex_mem_read  (ex_mem_read),
        .ex_mem_write (ex_mem_write),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_branch    (ex_branch),
        .ex_jump      (ex_jump),
        .ex_alu_src   (ex_alu_src),
        .ex_alu_op    (ex_alu_op),
        .ex_pc        (ex_pc),
        .ex_rs1_data  (ex_rs1_data),
        .ex_rs2_data  (ex_rs2_data),
        .ex_imm       (ex_imm),
        .ex_rs1       (ex_rs1),
        .ex_rs2       (ex_rs2),
        .ex_rd        (ex_rd),
        .ex_funct3    (ex_funct3)
    );

// =============================================================
// EX STAGE — Execute
// =============================================================

// --- Forwarding Unit ---
// Detects when a register being read in EX was written by a
// previous instruction still in the pipeline, and selects
// the forwarded value instead of the stale register file value.
    wire [1:0] fwd_a, fwd_b;

    wire        mem_reg_write;
    wire [4:0]  mem_rd;
    wire [31:0] mem_alu_result;

    forwarding_unit u_fwd (
        .ex_rs1        (ex_rs1),
        .ex_rs2        (ex_rs2),
        .mem_reg_write (mem_reg_write),
        .mem_rd        (mem_rd),
        .wb_reg_write  (wb_reg_write),
        .wb_rd         (wb_rd),
        .fwd_a         (fwd_a),
        .fwd_b         (fwd_b)
    );

// Forwarding MUXes — select correct operand for ALU
    reg [31:0] alu_in_a, alu_in_b_reg;

    always @(*) begin
        case (fwd_a)
            2'b00: alu_in_a = ex_rs1_data;   // no forward — use register file
            2'b01: alu_in_a = wb_data;        // forward from WB
            2'b10: alu_in_a = mem_alu_result; // forward from MEM
            default: alu_in_a = ex_rs1_data;
        endcase
        case (fwd_b)
            2'b00: alu_in_b_reg = ex_rs2_data;
            2'b01: alu_in_b_reg = wb_data;
            2'b10: alu_in_b_reg = mem_alu_result;
            default: alu_in_b_reg = ex_rs2_data;
        endcase
    end

// ALU second operand: forwarded register value OR immediate
    wire [31:0] alu_in_b = ex_alu_src ? ex_imm : alu_in_b_reg;

// ALU
    wire [31:0] ex_alu_result;
    wire        ex_zero;

    alu u_alu (
        .A      (alu_in_a),
        .B      (alu_in_b),
        .alu_op (ex_alu_op),
        .result (ex_alu_result),
        .zero   (ex_zero)
    );

// Branch target address: PC + immediate
    wire [31:0] ex_pc_target = ex_pc + ex_imm;

// Branch decision (resolved here in EX)
// For JALR the target is rs1 + imm (already computed by ALU)
    wire is_beq  = ex_branch & (ex_funct3 == 3'b000) &  ex_zero;
    wire is_bne  = ex_branch & (ex_funct3 == 3'b001) & ~ex_zero;
    wire is_blt  = ex_branch & (ex_funct3 == 3'b100) & $signed(alu_in_a) < $signed(alu_in_b_reg);
    wire is_bge  = ex_branch & (ex_funct3 == 3'b101) & $signed(alu_in_a) >= $signed(alu_in_b_reg);
    wire is_bltu = ex_branch & (ex_funct3 == 3'b110) & (alu_in_a < alu_in_b_reg);
    wire is_bgeu = ex_branch & (ex_funct3 == 3'b111) & (alu_in_a >= alu_in_b_reg);

    assign branch_taken  = is_beq | is_bne | is_blt | is_bge | is_bltu | is_bgeu | ex_jump;
    assign branch_target = ex_jump & ~ex_alu_src ? ex_alu_result : ex_pc_target;

// Flush IF/ID and ID/EX when branch is taken
    assign if_id_flush = branch_taken;
    assign id_ex_flush = branch_taken;

// =============================================================
// EX/MEM PIPELINE REGISTER
// =============================================================
    wire        mem_mem_read;
    wire        mem_mem_write;
    wire        mem_mem_to_reg;
    wire        mem_branch;
    wire        mem_jump;
    wire [2:0]  mem_funct3;
    wire        mem_zero;
    wire [31:0] mem_rs2_data;
    wire [31:0] mem_pc_target;

    ex_mem_reg u_ex_mem (
        .clk           (clk),
        .rst_n         (rst_n),
        .ex_reg_write  (ex_reg_write_ctrl),
        .ex_mem_read   (ex_mem_read),
        .ex_mem_write  (ex_mem_write),
        .ex_mem_to_reg (ex_mem_to_reg),
        .ex_branch     (ex_branch),
        .ex_jump       (ex_jump),
        .ex_funct3     (ex_funct3),
        .ex_alu_result (ex_alu_result),
        .ex_zero       (ex_zero),
        .ex_rs2_data   (alu_in_b_reg),
        .ex_pc_target  (ex_pc_target),
        .ex_rd         (ex_rd),
        .mem_reg_write (mem_reg_write),
        .mem_mem_read  (mem_mem_read),
        .mem_mem_write (mem_mem_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_branch    (mem_branch),
        .mem_jump      (mem_jump),
        .mem_funct3    (mem_funct3),
        .mem_alu_result(mem_alu_result),
        .mem_zero      (mem_zero),
        .mem_rs2_data  (mem_rs2_data),
        .mem_pc_target (mem_pc_target),
        .mem_rd        (mem_rd)
    );

// =============================================================
// MEM STAGE — Memory Access
// (memory read/write happen at top of file using mem_alu_result)
// =============================================================

// =============================================================
// MEM/WB PIPELINE REGISTER
// =============================================================
    wire        wb_mem_to_reg;
    wire [31:0] wb_read_data;
    wire [31:0] wb_alu_result;

    mem_wb_reg u_mem_wb (
        .clk           (clk),
        .rst_n         (rst_n),
        .mem_reg_write (mem_reg_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_read_data (mem_read_data),
        .mem_alu_result(mem_alu_result),
        .mem_rd        (mem_rd),
        .wb_reg_write  (wb_reg_write),
        .wb_mem_to_reg (wb_mem_to_reg),
        .wb_read_data  (wb_read_data),
        .wb_alu_result (wb_alu_result),
        .wb_rd         (wb_rd)
    );

// =============================================================
// WB STAGE — Write Back
// =============================================================
// Select between ALU result and memory data
    assign wb_data = wb_mem_to_reg ? wb_read_data : wb_alu_result;

// =============================================================
// HAZARD DETECTION UNIT
// =============================================================
    hazard_unit u_hazard (
        .id_ex_mem_read (ex_mem_read),
        .id_ex_rd       (ex_rd),
        .if_id_rs1      (id_rs1),
        .if_id_rs2      (id_rs2),
        .pc_stall       (pc_stall),
        .if_id_stall    (if_id_stall),
        .id_ex_flush    ()   // hazard flush handled separately below
    );

endmodule

// =============================================================
// FORWARDING UNIT
// =============================================================
module forwarding_unit (
    input  [4:0] ex_rs1,
    input  [4:0] ex_rs2,
    input        mem_reg_write,
    input  [4:0] mem_rd,
    input        wb_reg_write,
    input  [4:0] wb_rd,
    output reg [1:0] fwd_a,
    output reg [1:0] fwd_b
);
    always @(*) begin
        // Forward A
        if (mem_reg_write && (mem_rd != 0) && (mem_rd == ex_rs1))
            fwd_a = 2'b10;  // forward from MEM stage
        else if (wb_reg_write && (wb_rd != 0) && (wb_rd == ex_rs1))
            fwd_a = 2'b01;  // forward from WB stage
        else
            fwd_a = 2'b00;  // no forwarding

        // Forward B
        if (mem_reg_write && (mem_rd != 0) && (mem_rd == ex_rs2))
            fwd_b = 2'b10;
        else if (wb_reg_write && (wb_rd != 0) && (wb_rd == ex_rs2))
            fwd_b = 2'b01;
        else
            fwd_b = 2'b00;
    end
endmodule

// =============================================================
// HAZARD DETECTION UNIT
// =============================================================
module hazard_unit (
    input        id_ex_mem_read,  // is the instruction in EX a load?
    input  [4:0] id_ex_rd,        // destination register of that load
    input  [4:0] if_id_rs1,       // source registers of the next instruction
    input  [4:0] if_id_rs2,
    output reg   pc_stall,        // freeze the PC
    output reg   if_id_stall,     // freeze the IF/ID register
    output reg   id_ex_flush      // insert bubble into ID/EX
);
    always @(*) begin
        // Load-use hazard: a load is followed immediately by
        // an instruction that reads the loaded register
        if (id_ex_mem_read &&
            ((id_ex_rd == if_id_rs1) || (id_ex_rd == if_id_rs2))) begin
            pc_stall    = 1;
            if_id_stall = 1;
            id_ex_flush = 1;
        end else begin
            pc_stall    = 0;
            if_id_stall = 0;
            id_ex_flush = 0;
        end
    end
endmodule