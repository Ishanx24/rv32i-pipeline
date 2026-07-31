// =============================================================
// decoder.v — Instruction Decoder for RV32I
// =============================================================

`timescale 1ns/1ps

module decoder (
    input  [31:0] instr,

    // Control signals
    output reg [3:0]  alu_op,
    output reg        alu_src,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        mem_to_reg,
    output reg        branch,
    output reg        jump,

    // Decoded fields (passed to later stages)
    output [4:0]  rs1,
    output [4:0]  rs2,
    output [4:0]  rd,
    output [2:0]  funct3,
    output reg [31:0] imm
);

    // Extract fixed fields directly from instruction bits
    assign rs1    = instr[19:15];
    assign rs2    = instr[24:20];
    assign rd     = instr[11:7];
    assign funct3 = instr[14:12];

    // Internal wires for opcode and funct7
    wire [6:0] opcode = instr[6:0];
    wire [6:0] funct7 = instr[31:25];

    always @(*) begin
        // Default all signals to safe values
        alu_op     = 4'b0000;
        alu_src    = 0;
        reg_write  = 0;
        mem_read   = 0;
        mem_write  = 0;
        mem_to_reg = 0;
        branch     = 0;
        jump       = 0;
        imm        = 32'b0;

        case (opcode)

            // R-type: ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU
            7'b0110011: begin
                reg_write = 1;
                alu_src   = 0;  // B operand comes from rs2
                case ({funct7, funct3})
                    10'b0000000_000: alu_op = 4'b0000; // ADD
                    10'b0100000_000: alu_op = 4'b0001; // SUB
                    10'b0000000_111: alu_op = 4'b0010; // AND
                    10'b0000000_110: alu_op = 4'b0011; // OR
                    10'b0000000_100: alu_op = 4'b0100; // XOR
                    10'b0000000_001: alu_op = 4'b0101; // SLL
                    10'b0000000_101: alu_op = 4'b0110; // SRL
                    10'b0100000_101: alu_op = 4'b0111; // SRA
                    10'b0000000_010: alu_op = 4'b1000; // SLT
                    10'b0000000_011: alu_op = 4'b1001; // SLTU
                    default:         alu_op = 4'b0000;
                endcase
            end

            // I-type: ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI
            7'b0010011: begin
                reg_write = 1;
                alu_src   = 1;  // B operand comes from immediate
                // Sign-extend 12-bit immediate
                imm = {{20{instr[31]}}, instr[31:20]};
                case (funct3)
                    3'b000: alu_op = 4'b0000; // ADDI
                    3'b111: alu_op = 4'b0010; // ANDI
                    3'b110: alu_op = 4'b0011; // ORI
                    3'b100: alu_op = 4'b0100; // XORI
                    3'b010: alu_op = 4'b1000; // SLTI
                    3'b011: alu_op = 4'b1001; // SLTIU
                    3'b001: alu_op = 4'b0101; // SLLI
                    3'b101: alu_op = (funct7[5]) ? 4'b0111 : 4'b0110; // SRAI : SRLI
                    default: alu_op = 4'b0000;
                endcase
            end

            // Load: LW, LH, LB, LHU, LBU
            7'b0000011: begin
                reg_write  = 1;
                mem_read   = 1;
                mem_to_reg = 1;
                alu_src    = 1;  // address = rs1 + imm
                alu_op     = 4'b0000; // ADD
                imm = {{20{instr[31]}}, instr[31:20]};
            end

            // Store: SW, SH, SB
            7'b0100011: begin
                mem_write = 1;
                alu_src   = 1;  // address = rs1 + imm
                alu_op    = 4'b0000; // ADD
                // S-type immediate: split across two fields
                imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            end

            // Branch: BEQ, BNE, BLT, BGE, BLTU, BGEU
            7'b1100011: begin
                branch  = 1;
                alu_src = 0;   // compare two registers
                alu_op  = 4'b0001; // SUB (zero flag tells us if equal)
                // B-type immediate (PC-relative offset)
                imm = {{19{instr[31]}}, instr[31], instr[7],
                        instr[30:25], instr[11:8], 1'b0};
            end

            // LUI
            7'b0110111: begin
                reg_write  = 1;
                alu_src    = 1;
                alu_op     = 4'b1010; // pass immediate through ALU
                // U-type: upper 20 bits, lower 12 zeroed
                imm = {instr[31:12], 12'b0};
            end

            // AUIPC
            7'b0010111: begin
                reg_write = 1;
                alu_src   = 1;
                alu_op    = 4'b0000; // ADD (PC + imm, handled in EX stage)
                imm = {instr[31:12], 12'b0};
            end

            // JAL
            7'b1101111: begin
                reg_write = 1;
                jump      = 1;
                // J-type immediate
                imm = {{11{instr[31]}}, instr[31], instr[19:12],
                        instr[20], instr[30:21], 1'b0};
            end

            // JALR
            7'b1100111: begin
                reg_write = 1;
                jump      = 1;
                alu_src   = 1;
                alu_op    = 4'b0000; // ADD (rs1 + imm)
                imm = {{20{instr[31]}}, instr[31:20]};
            end

            default: begin
                // NOP or unknown instruction — all signals stay at defaults
            end

        endcase
    end

endmodule