// =============================================================
// pipeline_regs.v — All 4 Pipeline Registers for RV32I
// =============================================================
// Each register sits between two stages and captures outputs
// on the rising clock edge, holding them steady for the next stage.
// flush: clears the register to NOP (used for branch/hazard)
// stall: freezes the register (keeps current value)
// =============================================================

`timescale 1ns/1ps

// -------------------------------------------------------------
// IF/ID Register
// Sits between Instruction Fetch and Instruction Decode
// Captures: PC and the fetched instruction
// -------------------------------------------------------------
module if_id_reg (
    input        clk,
    input        rst_n,
    input        flush,   // 1 = insert NOP (branch taken)
    input        stall,   // 1 = freeze (load-use hazard)

    input  [31:0] if_pc,
    input  [31:0] if_instr,

    output reg [31:0] id_pc,
    output reg [31:0] id_instr
);
    always @(posedge clk) begin
        if (!rst_n || flush) begin
            id_pc    <= 32'b0;
            id_instr <= 32'h00000013; // NOP = ADDI x0, x0, 0
        end else if (!stall) begin
            id_pc    <= if_pc;
            id_instr <= if_instr;
        end
        // if stall: do nothing, keep current values
    end
endmodule

// -------------------------------------------------------------
// ID/EX Register
// Sits between Instruction Decode and Execute
// Captures: control signals, register values, immediate, addresses
// -------------------------------------------------------------
module id_ex_reg (
    input        clk,
    input        rst_n,
    input        flush,

    // Control signals from decoder
    input        id_reg_write,
    input        id_mem_read,
    input        id_mem_write,
    input        id_mem_to_reg,
    input        id_branch,
    input        id_jump,
    input        id_alu_src,
    input  [3:0] id_alu_op,

    // Data
    input  [31:0] id_pc,
    input  [31:0] id_rs1_data,
    input  [31:0] id_rs2_data,
    input  [31:0] id_imm,
    input  [4:0]  id_rs1,
    input  [4:0]  id_rs2,
    input  [4:0]  id_rd,
    input  [2:0]  id_funct3,

    // Outputs to EX stage
    output reg        ex_reg_write,
    output reg        ex_mem_read,
    output reg        ex_mem_write,
    output reg        ex_mem_to_reg,
    output reg        ex_branch,
    output reg        ex_jump,
    output reg        ex_alu_src,
    output reg [3:0]  ex_alu_op,

    output reg [31:0] ex_pc,
    output reg [31:0] ex_rs1_data,
    output reg [31:0] ex_rs2_data,
    output reg [31:0] ex_imm,
    output reg [4:0]  ex_rs1,
    output reg [4:0]  ex_rs2,
    output reg [4:0]  ex_rd,
    output reg [2:0]  ex_funct3
);
    always @(posedge clk) begin
        if (!rst_n || flush) begin
            // Flush: zero out all control signals — effectively a NOP
            ex_reg_write  <= 0;
            ex_mem_read   <= 0;
            ex_mem_write  <= 0;
            ex_mem_to_reg <= 0;
            ex_branch     <= 0;
            ex_jump       <= 0;
            ex_alu_src    <= 0;
            ex_alu_op     <= 4'b0;
            ex_pc         <= 0;
            ex_rs1_data   <= 0;
            ex_rs2_data   <= 0;
            ex_imm        <= 0;
            ex_rs1        <= 0;
            ex_rs2        <= 0;
            ex_rd         <= 0;
            ex_funct3     <= 0;
        end else begin
            ex_reg_write  <= id_reg_write;
            ex_mem_read   <= id_mem_read;
            ex_mem_write  <= id_mem_write;
            ex_mem_to_reg <= id_mem_to_reg;
            ex_branch     <= id_branch;
            ex_jump       <= id_jump;
            ex_alu_src    <= id_alu_src;
            ex_alu_op     <= id_alu_op;
            ex_pc         <= id_pc;
            ex_rs1_data   <= id_rs1_data;
            ex_rs2_data   <= id_rs2_data;
            ex_imm        <= id_imm;
            ex_rs1        <= id_rs1;
            ex_rs2        <= id_rs2;
            ex_rd         <= id_rd;
            ex_funct3     <= id_funct3;
        end
    end
endmodule

// -------------------------------------------------------------
// EX/MEM Register
// Sits between Execute and Memory Access
// Captures: ALU result, store data, control signals
// -------------------------------------------------------------
module ex_mem_reg (
    input        clk,
    input        rst_n,

    // Control signals
    input        ex_reg_write,
    input        ex_mem_read,
    input        ex_mem_write,
    input        ex_mem_to_reg,
    input        ex_branch,
    input        ex_jump,
    input  [2:0] ex_funct3,

    // Data
    input  [31:0] ex_alu_result,
    input          ex_zero,
    input  [31:0] ex_rs2_data,
    input  [31:0] ex_pc_target,
    input  [4:0]  ex_rd,

    // Outputs to MEM stage
    output reg        mem_reg_write,
    output reg        mem_mem_read,
    output reg        mem_mem_write,
    output reg        mem_mem_to_reg,
    output reg        mem_branch,
    output reg        mem_jump,
    output reg [2:0]  mem_funct3,

    output reg [31:0] mem_alu_result,
    output reg        mem_zero,
    output reg [31:0] mem_rs2_data,
    output reg [31:0] mem_pc_target,
    output reg [4:0]  mem_rd
);
    always @(posedge clk) begin
        if (!rst_n) begin
            mem_reg_write  <= 0;
            mem_mem_read   <= 0;
            mem_mem_write  <= 0;
            mem_mem_to_reg <= 0;
            mem_branch     <= 0;
            mem_jump       <= 0;
            mem_funct3     <= 0;
            mem_alu_result <= 0;
            mem_zero       <= 0;
            mem_rs2_data   <= 0;
            mem_pc_target  <= 0;
            mem_rd         <= 0;
        end else begin
            mem_reg_write  <= ex_reg_write;
            mem_mem_read   <= ex_mem_read;
            mem_mem_write  <= ex_mem_write;
            mem_mem_to_reg <= ex_mem_to_reg;
            mem_branch     <= ex_branch;
            mem_jump       <= ex_jump;
            mem_funct3     <= ex_funct3;
            mem_alu_result <= ex_alu_result;
            mem_zero       <= ex_zero;
            mem_rs2_data   <= ex_rs2_data;
            mem_pc_target  <= ex_pc_target;
            mem_rd         <= ex_rd;
        end
    end
endmodule

// -------------------------------------------------------------
// MEM/WB Register
// Sits between Memory Access and Write-Back
// Captures: memory data or ALU result, write-back control
// -------------------------------------------------------------
module mem_wb_reg (
    input        clk,
    input        rst_n,

    // Control signals
    input        mem_reg_write,
    input        mem_mem_to_reg,

    // Data
    input  [31:0] mem_read_data,
    input  [31:0] mem_alu_result,
    input  [4:0]  mem_rd,

    // Outputs to WB stage
    output reg        wb_reg_write,
    output reg        wb_mem_to_reg,
    output reg [31:0] wb_read_data,
    output reg [31:0] wb_alu_result,
    output reg [4:0]  wb_rd
);
    always @(posedge clk) begin
        if (!rst_n) begin
            wb_reg_write  <= 0;
            wb_mem_to_reg <= 0;
            wb_read_data  <= 0;
            wb_alu_result <= 0;
            wb_rd         <= 0;
        end else begin
            wb_reg_write  <= mem_reg_write;
            wb_mem_to_reg <= mem_mem_to_reg;
            wb_read_data  <= mem_read_data;
            wb_alu_result <= mem_alu_result;
            wb_rd         <= mem_rd;
        end
    end
endmodule