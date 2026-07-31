// =============================================================
// tb_regfile.v — Testbench for the Register File
// =============================================================

`timescale 1ns/1ps

module tb_regfile;

    reg        clk;
    reg        rst_n;
    reg  [4:0]  rs1_addr;
    reg  [4:0]  rs2_addr;
    reg  [4:0]  rd_addr;
    reg  [31:0] rd_data;
    reg         rd_we;

    wire [31:0] rs1_data;
    wire [31:0] rs2_data;

    // Connect testbench signals to the regfile module
    regfile uut (
        .clk      (clk),
        .rst_n    (rst_n),
        .rs1_addr (rs1_addr),
        .rs1_data (rs1_data),
        .rs2_addr (rs2_addr),
        .rs2_data (rs2_data),
        .rd_addr  (rd_addr),
        .rd_data  (rd_data),
        .rd_we    (rd_we)
    );

    // Clock: 10ns period
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        // Creates the waveform file — open with GTKWave after running
        $dumpfile("sim/regfile.vcd");
        $dumpvars(0, tb_regfile);

        $display("=== Register File Tests ===");

        // Initialise all inputs
        rst_n    = 0;
        rd_we    = 0;
        rd_addr  = 0;
        rd_data  = 0;
        rs1_addr = 0;
        rs2_addr = 0;

        // -------------------------------------------------
        // TEST 1: After reset, all registers should be 0
        // -------------------------------------------------
        $display("\n[Test 1] Reset check");
        repeat(3) @(posedge clk);
        rst_n = 1;
        @(posedge clk);
        rs1_addr = 1; #1;
        if (rs1_data === 32'b0)
            $display("  PASS: x1 is 0 after reset");
        else
            $display("  FAIL: x1 = %0d after reset", rs1_data);

        // -------------------------------------------------
        // TEST 2: Write x1=10, read it back
        // -------------------------------------------------
        $display("\n[Test 2] Write x1=10, read back");
        @(posedge clk);
        rd_addr <= 5'd1;
        rd_data <= 32'd10;
        rd_we   <= 1;
        @(posedge clk);
        rd_we <= 0;
        rs1_addr = 5'd1; #1;
        if (rs1_data === 32'd10)
            $display("  PASS: x1 = 10");
        else
            $display("  FAIL: x1 = %0d (expected 10)", rs1_data);

        // -------------------------------------------------
        // TEST 3: Write x2=20, read x1 and x2 simultaneously
        // -------------------------------------------------
        $display("\n[Test 3] Simultaneous read of x1 and x2");
        @(posedge clk);
        rd_addr <= 5'd2;
        rd_data <= 32'd20;
        rd_we   <= 1;
        @(posedge clk);
        rd_we <= 0;
        rs1_addr = 5'd1;
        rs2_addr = 5'd2;
        #1;
        if (rs1_data === 32'd10 && rs2_data === 32'd20)
            $display("  PASS: x1=10, x2=20 simultaneously");
        else
            $display("  FAIL: x1=%0d x2=%0d (expected 10, 20)", rs1_data, rs2_data);

        // -------------------------------------------------
        // TEST 4: Write to x0 — must be ignored
        // -------------------------------------------------
        $display("\n[Test 4] Write to x0 (must be ignored)");
        @(posedge clk);
        rd_addr <= 5'd0;
        rd_data <= 32'hDEADBEEF;
        rd_we   <= 1;
        @(posedge clk);
        rd_we <= 0;
        rs1_addr = 5'd0; #1;
        if (rs1_data === 32'b0)
            $display("  PASS: x0 is still 0");
        else
            $display("  FAIL: x0 = 0x%08h (should be 0)", rs1_data);

        // -------------------------------------------------
        // TEST 5: rd_we=0 must not write anything
        // -------------------------------------------------
        $display("\n[Test 5] Write disabled (rd_we=0)");
        @(posedge clk);
        rd_addr <= 5'd3;
        rd_data <= 32'd99;
        rd_we   <= 0;
        @(posedge clk);
        rs1_addr = 5'd3; #1;
        if (rs1_data === 32'b0)
            $display("  PASS: x3 unchanged (still 0)");
        else
            $display("  FAIL: x3 = %0d (should be 0)", rs1_data);

        // -------------------------------------------------
        // TEST 6: Overwrite an existing value
        // -------------------------------------------------
        $display("\n[Test 6] Overwrite x1 from 10 to 999");
        @(posedge clk);
        rd_addr <= 5'd1;
        rd_data <= 32'd999;
        rd_we   <= 1;
        @(posedge clk);
        rd_we <= 0;
        rs1_addr = 5'd1; #1;
        if (rs1_data === 32'd999)
            $display("  PASS: x1 = 999");
        else
            $display("  FAIL: x1 = %0d (expected 999)", rs1_data);

        $display("\n=== All tests done ===");
        #10 $finish;
    end

endmodule