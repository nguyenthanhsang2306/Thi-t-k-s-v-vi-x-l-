`timescale 1ns/1ps
import tb_pkg::*;

module driver (
    input  logic        clk,
    input  logic [31:0] dut_pc,
    input  logic [31:0] dut_instr,
    input  logic [3:0]  dut_flags,
    output logic        reset,
    output logic        monitor_en,
    output logic [3:0]  test_id,
    output logic [31:0] cycle_num
);
    initial begin
        reset      = 1'b1;
        monitor_en = 1'b0;
        test_id    = 4'd0;
        cycle_num  = 32'd0;
    end

    task automatic apply_reset(input int hold_ns, input string label, input bit is_midrun);
        monitor_en = 1'b0;
        reset      = 1'b1;
        #(hold_ns);
        tb_top.u_ref.reset_cpu();
        tb_top.u_sb.check_reset(dut_pc, dut_flags, label);
        tb_top.u_cov.record_reset(is_midrun);
        @(negedge clk);
        reset = 1'b0;
    endtask

    task automatic load_memories(input string imem_hex, input string dmem_hex);
        for (int i = 0; i < 256; i++) begin
            tb_top.dut.imem.RAM[i] = 32'h00000000;
            tb_top.dut.dmem.RAM[i] = 32'h00000000;
        end
        for (int i = 0; i < 15; i++)
            tb_top.dut.arm_core.dp.rf.rf[i] = 32'hxxxxxxxx;

        $readmemh(imem_hex, tb_top.dut.imem.RAM);
        if (dmem_hex != "")
            $readmemh(dmem_hex, tb_top.dut.dmem.RAM);

        tb_top.u_ref.clear_all();
        if (dmem_hex != "")
            tb_top.u_ref.load_dmem(dmem_hex);
    endtask

    task automatic run_until_halt(input int max_cycles);
        bit halted;
        halted = 1'b0;
        monitor_en = 1'b1;
        for (int c = 0; c < max_cycles; c++) begin
            cycle_num = c;
            @(posedge clk);
            #3; // wait past monitor (#1) + scoreboard (#1)
            if (dut_instr === 32'hEAFFFFFE) begin
                halted = 1'b1;
                break;
            end
        end
        monitor_en = 1'b0;
        if (!halted) begin
            tb_top.u_sb.log_msg($sformatf("  [FAIL] Timeout: program did not reach HALT within %0d cycles", max_cycles));
            tb_top.u_sb.total_fail++;
            tb_top.u_sb.test_fail++;
        end
    endtask

    task automatic run_suite(
        input logic [3:0] tid,
        input string      name,
        input string      imem_hex,
        input string      dmem_hex,
        input int         max_cycles
    );
        test_id = tid;
        tb_top.u_sb.begin_test(name);
        load_memories(imem_hex, dmem_hex);
        apply_reset(12, {name, " cold reset"}, 1'b0);
        run_until_halt(max_cycles);
        tb_top.u_sb.end_test(name);
    endtask

    task automatic run_reset_seq_suite();
        test_id = 4'd6;
        tb_top.u_sb.begin_test("TEST 6: RESET / SEQUENTIAL (Cold Reset, Mid-Run Reset & Re-Execution)");
        load_memories("testbench/tests/test_reset_seq.hex", "");
        apply_reset(12, "TEST 6 initial cold reset", 1'b0);

        // Execute first 5 instructions so PC > 0 and Flags != 0 (SUBS R3, R1, R2 sets N=1)
        monitor_en = 1'b1;
        for (int c = 0; c < 5; c++) begin
            cycle_num = c;
            @(posedge clk);
            #3;
        end
        monitor_en = 1'b0;

        tb_top.u_sb.log_msg($sformatf("  [INFO] Mid-run state before reset: PC=0x%08X Flags=%04b -> asserting reset", dut_pc, dut_flags));
        apply_reset(12, "TEST 6 mid-run reset", 1'b1);

        // Re-execute full program from PC=0 to HALT
        run_until_halt(40);
        tb_top.u_sb.end_test("TEST 6: RESET / SEQUENTIAL (Cold Reset, Mid-Run Reset & Re-Execution)");
    endtask
endmodule
