`timescale 1ns/1ps
import tb_pkg::*;

module scoreboard (
    input  logic         exp_valid,
    input  var mon_txn_t mon_txn,
    input  var exp_txn_t exp_txn
);
    int log_fd;
    int total_checks = 0;
    int total_pass   = 0;
    int total_fail   = 0;
    int test_pass    = 0;
    int test_fail    = 0;

    task automatic open_log(input string filepath);
        log_fd = $fopen(filepath, "w");
        if (log_fd == 0)
            $fatal(1, "Scoreboard: cannot open log file %s", filepath);
    endtask

    task automatic log_msg(input string msg);
        $display("%s", msg);
        if (log_fd != 0)
            $fwrite(log_fd, "%s\n", msg);
    endtask

    task automatic begin_test(input string test_name);
        test_pass = 0;
        test_fail = 0;
        log_msg("================================================================================");
        log_msg($sformatf("[START] %s", test_name));
        log_msg("--------------------------------------------------------------------------------");
    endtask

    task automatic end_test(input string test_name);
        string status;
        status = (test_fail == 0) ? "PASS" : "FAIL";
        log_msg("--------------------------------------------------------------------------------");
        log_msg($sformatf("[END  ] %s -> %s (checks=%0d, pass=%0d, fail=%0d)",
                test_name, status, test_pass + test_fail, test_pass, test_fail));
    endtask

    task automatic check_reset(input logic [31:0] dut_pc, input logic [3:0] dut_flags, input string label);
        total_checks++;
        if ((dut_pc === 32'h00000000) && (dut_flags === 4'b0000)) begin
            total_pass++;
            test_pass++;
            log_msg($sformatf("  [PASS] RESET (%s): PC=0x%08X Flags=%04b", label, dut_pc, dut_flags));
        end else begin
            total_fail++;
            test_fail++;
            log_msg($sformatf("  [FAIL] RESET (%s): DUT(PC=0x%08X, Flags=%04b) != EXP(PC=0x00000000, Flags=0000)",
                    label, dut_pc, dut_flags));
        end
    endtask

    task automatic close_log();
        log_msg("================================================================================");
        log_msg($sformatf("FINAL SCOREBOARD SUMMARY: total=%0d, pass=%0d, fail=%0d -> %s",
                total_checks, total_pass, total_fail,
                (total_fail == 0) ? "ALL TESTS PASSED" : "VERIFICATION FAILED"));
        log_msg("================================================================================");
        if (log_fd != 0)
            $fclose(log_fd);
    endtask

    always @(posedge exp_valid) begin
        bit mismatch;
        string diff_str;
        instr_kind_e kind;

        mismatch = 1'b0;
        diff_str = "";
        kind     = classify_instr(mon_txn.instr);

        if (mon_txn.pc !== exp_txn.pc) begin
            mismatch = 1'b1;
            diff_str = {diff_str, $sformatf(" PC(dut=%08X,exp=%08X)", mon_txn.pc, exp_txn.pc)};
        end
        if (mon_txn.next_pc !== exp_txn.next_pc) begin
            mismatch = 1'b1;
            diff_str = {diff_str, $sformatf(" NextPC(dut=%08X,exp=%08X)", mon_txn.next_pc, exp_txn.next_pc)};
        end
        if (mon_txn.alu_result !== exp_txn.alu_result) begin
            mismatch = 1'b1;
            diff_str = {diff_str, $sformatf(" ALURes(dut=%08X,exp=%08X)", mon_txn.alu_result, exp_txn.alu_result)};
        end
        if (mon_txn.reg_write !== exp_txn.reg_write) begin
            mismatch = 1'b1;
            diff_str = {diff_str, $sformatf(" RegW(dut=%b,exp=%b)", mon_txn.reg_write, exp_txn.reg_write)};
        end
        if (mon_txn.mem_write !== exp_txn.mem_write) begin
            mismatch = 1'b1;
            diff_str = {diff_str, $sformatf(" MemW(dut=%b,exp=%b)", mon_txn.mem_write, exp_txn.mem_write)};
        end
        if (mon_txn.pc_src !== exp_txn.pc_src) begin
            mismatch = 1'b1;
            diff_str = {diff_str, $sformatf(" PCSrc(dut=%b,exp=%b)", mon_txn.pc_src, exp_txn.pc_src)};
        end
        if (mon_txn.flags_after !== exp_txn.flags_after) begin
            mismatch = 1'b1;
            diff_str = {diff_str, $sformatf(" Flags(dut=%04b,exp=%04b)", mon_txn.flags_after, exp_txn.flags_after)};
        end
        if (exp_txn.reg_write && (exp_txn.rd != 4'd15)) begin
            if (mon_txn.result !== exp_txn.result) begin
                mismatch = 1'b1;
                diff_str = {diff_str, $sformatf(" Res(dut=%08X,exp=%08X)", mon_txn.result, exp_txn.result)};
            end
            if (mon_txn.rd_val_after !== exp_txn.rd_val_after) begin
                mismatch = 1'b1;
                diff_str = {diff_str, $sformatf(" R%0d(dut=%08X,exp=%08X)", exp_txn.rd, mon_txn.rd_val_after, exp_txn.rd_val_after)};
            end
        end
        if (exp_txn.mem_write) begin
            if (mon_txn.write_data !== exp_txn.write_data) begin
                mismatch = 1'b1;
                diff_str = {diff_str, $sformatf(" WData(dut=%08X,exp=%08X)", mon_txn.write_data, exp_txn.write_data)};
            end
            if (mon_txn.dmem_val_after !== exp_txn.dmem_val_after) begin
                mismatch = 1'b1;
                diff_str = {diff_str, $sformatf(" DMEM[%02X](dut=%08X,exp=%08X)", exp_txn.alu_result[9:2]*4, mon_txn.dmem_val_after, exp_txn.dmem_val_after)};
            end
        end
        if (kind == OP_LDR && exp_txn.cond_ex) begin
            if (mon_txn.read_data !== exp_txn.read_data) begin
                mismatch = 1'b1;
                diff_str = {diff_str, $sformatf(" RData(dut=%08X,exp=%08X)", mon_txn.read_data, exp_txn.read_data)};
            end
        end

        total_checks++;
        if (!mismatch) begin
            total_pass++;
            test_pass++;
            log_msg($sformatf("  [PASS] cyc=%03d PC=%02X %s (%08X) | ALURes=%08X Res=%08X RW=%b MW=%b PCS=%b Flags=%04b -> NextPC=%02X",
                    mon_txn.cycle_num, mon_txn.pc[7:0], instr_name(kind), mon_txn.instr,
                    mon_txn.alu_result, mon_txn.result,
                    mon_txn.reg_write, mon_txn.mem_write, mon_txn.pc_src,
                    mon_txn.flags_after, mon_txn.next_pc[7:0]));
        end else begin
            total_fail++;
            test_fail++;
            log_msg($sformatf("  [FAIL] cyc=%03d PC=%02X %s (%08X) | MISMATCH:%s",
                    mon_txn.cycle_num, mon_txn.pc[7:0], instr_name(kind), mon_txn.instr, diff_str));
        end
    end
endmodule
