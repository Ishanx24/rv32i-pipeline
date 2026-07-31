# RV32I 5-Stage Pipelined Processor Core

A 32-bit RISC-V pipelined processor core implemented in Verilog-2001, simulated using Icarus Verilog and verified with GTKWave waveform analysis.

---

## Architecture

The processor implements the classical 5-stage RISC pipeline:

```
IF → ID → EX → MEM → WB
```

| Stage | Name | Description |
|-------|------|-------------|
| IF | Instruction Fetch | Reads instruction from memory at PC, increments PC by 4 |
| ID | Instruction Decode | Decodes opcode, reads register file, generates immediate and control signals |
| EX | Execute | ALU performs computation, branch condition evaluated, forwarding applied |
| MEM | Memory Access | Loads or stores data in memory |
| WB | Write-Back | Writes result back to register file |

---

## Features

- Full RV32I base instruction set (arithmetic, logic, shifts, loads, stores, branches, jumps)
- Hazard Detection Unit — detects load-use hazards and inserts stall cycles automatically
- Data Forwarding Unit — resolves RAW hazards by forwarding results from EX/MEM and MEM/WB stages directly to the EX stage, eliminating unnecessary stalls
- Branch resolution in the EX stage with pipeline flush on taken branches
- Unified instruction and data memory model

---

## File Structure

```
rv32i_pipeline/
├── rtl/
│   ├── regfile.v      — 32x32-bit register file (x0 hardwired to 0)
│   ├── alu.v          — ALU supporting all RV32I operations
│   ├── decoder.v      — Instruction decoder and control signal generator
│   ├── pipeline.v     — IF/ID, ID/EX, EX/MEM, MEM/WB pipeline registers
│   └── core.v         — Top-level processor core (+ forwarding & hazard units)
├── tb/
│   ├── tb_regfile.v   — Register file testbench
│   ├── tb_alu.v       — ALU testbench
│   ├── tb_decoder.v   — Decoder testbench
│   ├── tb_pipeline.v  — Pipeline register testbench
│   └── tb_core.v      — Full core integration testbench
├── sim/               — Simulation output (.vvp, .vcd files)
├── run.bat            — Build and run script (Windows)
└── README.md
```

---

## Simulation

### Requirements
- [Icarus Verilog](http://bleyer.org/icarus) — compiler and simulator
- [GTKWave](http://gtkwave.sourceforge.net) — waveform viewer (included in Icarus Windows installer)

### Running Tests

Use the provided `run.bat` script from the project root:

```bash
# Test individual modules
run regfile
run alu
run decoder
run pipeline

# Run the full core integration test
run core
```

### Viewing Waveforms

After running any simulation, open the generated `.vcd` file in GTKWave:

```bash
gtkwave sim/core.vcd
```

---

## Test Program

The core testbench runs the following RISC-V program:

```asm
addi x1, x0, 10      # x1 = 10
addi x2, x0, 20      # x2 = 20
add  x3, x1, x2      # x3 = 30  — tests data forwarding
sw   x3, 0(x0)       # mem[0] = 30
lw   x4, 0(x0)       # x4 = 30  — tests load instruction
addi x5, x4, 5       # x5 = 35  — tests load-use hazard stall
```

### Expected Results

| Register | Expected Value | Test |
|----------|---------------|------|
| x1 | 10 | Basic ADDI |
| x2 | 20 | Basic ADDI |
| x3 | 30 | ADD with forwarding |
| x4 | 30 | Load from memory |
| x5 | 35 | ADDI after load (hazard stall) |

---

## Hazard Handling

### Data Forwarding (RAW Hazards)
When an instruction in EX needs a value being computed by the instruction ahead of it in MEM or WB, the forwarding unit detects the dependency and routes the result directly to the ALU input — no stall needed.

```
ADD x3, x1, x2   ← writes x3 (in EX)
ADD x4, x3, x5   ← needs x3 (forwarded from EX/MEM register)
```

### Load-Use Hazard (Unavoidable Stall)
When a load is immediately followed by an instruction that reads the loaded register, one stall cycle is inserted — the result cannot be forwarded because the memory read hasn't completed yet.

```
LW   x4, 0(x0)   ← x4 available after MEM stage
ADDI x5, x4, 5   ← needs x4 at EX stage → 1 stall inserted
```

---

## Tools

| Tool | Version | Purpose |
|------|---------|---------|
| Icarus Verilog | 12.0 | Compilation and simulation |
| GTKWave | 3.3.x | Waveform analysis |
| VS Code | — | Editor (with Verilog-HDL extension) |
