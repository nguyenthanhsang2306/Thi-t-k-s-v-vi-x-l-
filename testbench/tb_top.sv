`timescale 1ns/1ps

import tb_pkg::*;

module tb_top;
    logic        clk;
    logic        reset;
    logic [31:0] WriteData, DataAdr;
    logic        MemWrite;

    // Verification control & bus signals
    logic        monitor_en;
    logic [3:0]  test_id;
    logic [31:0] cycle_num;
    logic        mon_valid, exp_valid;
    mon_txn_t    mon_txn;
    exp_txn_t    exp_txn;

    // 10 ns clock (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // DUT
    top #(.MEM_DEPTH(256), .IMEM_FILE("")) dut (
        .clk       (clk),
        .reset     (reset),
        .WriteData (WriteData),
        .DataAdr   (DataAdr),
        .MemWrite  (MemWrite)
    );

    // Probed architectural & datapath wires from DUT
    wire [31:0] w_pc         = dut.PC;
    wire [31:0] w_instr      = dut.Instr;
    wire [31:0] w_src_a      = dut.arm_core.dp.SrcA;
    wire [31:0] w_src_b      = dut.arm_core.dp.SrcB;
    wire [31:0] w_alu_res    = dut.arm_core.ALUResult;
    wire [31:0] w_write_data = dut.WriteData;
    wire [31:0] w_read_data  = dut.ReadData;
    wire [31:0] w_result     = dut.arm_core.dp.Result;
    wire        w_reg_write  = dut.arm_core.RegWrite;
    wire        w_mem_write  = dut.MemWrite;
    wire        w_pc_src     = dut.arm_core.PCSrc;
    wire        w_cond_ex    = dut.arm_core.c.cl.CondEx;
    wire [3:0]  w_flags      = dut.arm_core.c.cl.Flags;

    driver u_drv (
        .clk        (clk),
        .dut_pc     (w_pc),
        .dut_instr  (w_instr),
        .dut_flags  (w_flags),
        .reset      (reset),
        .monitor_en (monitor_en),
        .test_id    (test_id),
        .cycle_num  (cycle_num)
    );

    monitor u_mon (
        .clk            (clk),
        .reset          (reset),
        .monitor_en     (monitor_en),
        .test_id        (test_id),
        .cycle_num      (cycle_num),
        .dut_pc         (w_pc),
        .dut_instr      (w_instr),
        .dut_src_a      (w_src_a),
        .dut_src_b      (w_src_b),
        .dut_alu_result (w_alu_res),
        .dut_write_data (w_write_data),
        .dut_read_data  (w_read_data),
        .dut_result     (w_result),
        .dut_reg_write  (w_reg_write),
        .dut_mem_write  (w_mem_write),
        .dut_pc_src     (w_pc_src),
        .dut_cond_ex    (w_cond_ex),
        .dut_flags      (w_flags),
        .dut_rf         (dut.arm_core.dp.rf.rf),
        .dut_dmem       (dut.dmem.RAM),
        .mon_valid      (mon_valid),
        .mon_txn        (mon_txn)
    );

    reference_model u_ref (
        .mon_valid (mon_valid),
        .mon_txn   (mon_txn),
        .exp_valid (exp_valid),
        .exp_txn   (exp_txn)
    );

    scoreboard u_sb (
        .exp_valid (exp_valid),
        .mon_txn   (mon_txn),
        .exp_txn   (exp_txn)
    );

    coverage u_cov (
        .exp_valid (exp_valid),
        .mon_txn   (mon_txn)
    );

    initial begin
        $dumpfile("testbench/results/sim_wave.vcd");
        $dumpvars(0, tb_top);

        u_sb.open_log("testbench/results/simulation.log");
        u_sb.log_msg("ARM SINGLE-CYCLE PROCESSOR - DESIGN VERIFICATION LOG");

        u_drv.run_suite(4'd1, "TEST 1: ADD / SUB (Arithmetic & Boundary)",
                        "testbench/tests/test_add_sub.hex",
                        "testbench/tests/test_add_sub_dmem.hex", 40);

        u_drv.run_suite(4'd2, "TEST 2: AND / ORR (Bitwise Logic Patterns)",
                        "testbench/tests/test_logic.hex",
                        "testbench/tests/test_logic_dmem.hex", 40);

        u_drv.run_suite(4'd3, "TEST 3: LDR / STR (Memory Read, Write, Overwrite, RAW)",
                        "testbench/tests/test_memory.hex",
                        "testbench/tests/test_memory_dmem.hex", 40);

        u_drv.run_suite(4'd4, "TEST 4: BEQ (Taken, Not-Taken, Forward & Backward Loop)",
                        "testbench/tests/test_branch.hex",
                        "", 60);

        u_drv.run_suite(4'd5, "TEST 5: INTEGRATION (All 7 Instructions + Data Deps + Mem + Branch)",
                        "testbench/tests/test_integration.hex",
                        "testbench/tests/test_integration_dmem.hex", 40);

        u_drv.run_reset_seq_suite();

        u_cov.write_report("testbench/results/coverage_summary.txt");
        u_sb.close_log();

        #10;
        $finish;
    end
endmodule
