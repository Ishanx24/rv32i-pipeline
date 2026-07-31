@echo off
if "%1"=="core" (
    iverilog -g2001 -s tb_core -o sim/core_sim.vvp rtl/regfile.v rtl/alu.v rtl/decoder.v rtl/pipeline.v rtl/core.v tb/tb_core.v
    if %errorlevel% neq 0 (echo Compile FAILED & exit /b 1)
    vvp sim/core_sim.vvp
) else (
    iverilog -g2001 -s tb_%1 -o sim/%1_sim.vvp rtl/%1.v tb/tb_%1.v
    if %errorlevel% neq 0 (echo Compile FAILED & exit /b 1)
    vvp sim/%1_sim.vvp
)