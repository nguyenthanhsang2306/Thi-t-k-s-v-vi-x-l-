`timescale 1ns/1ps
import tb_pkg::*;

module coverage (
    input  logic         exp_valid,
    input  var mon_txn_t mon_txn
);
    // 1. Instruction coverage
    int add_cnt = 0;
    int sub_cnt = 0;
    int and_cnt = 0;
    int orr_cnt = 0;
    int ldr_cnt = 0;
    int str_cnt = 0;
    int beq_cnt = 0;
    int b_cnt   = 0;

    // 2. Branch coverage
    int beq_taken_cnt     = 0;
    int beq_not_taken_cnt = 0;
    int beq_forward_cnt   = 0;
    int beq_backward_cnt  = 0;

    // 3. Memory coverage
    int mem_addr_read_cnt  [0:255];
    int mem_addr_write_cnt [0:255];
    int mem_unique_addrs   = 0;
    int mem_overwrite_cnt  = 0;
    int mem_raw_cnt        = 0;
    int mem_zero_data_cnt  = 0;
    int mem_nonzero_cnt    = 0;

    // 4. Operand coverage
    int op_zero_cnt       = 0;
    int op_equal_cnt      = 0;
    int op_unequal_cnt    = 0;
    int op_pos_cnt        = 0;
    int op_neg_cnt        = 0;
    int op_boundary_cnt   = 0;
    int op_all_ones_cnt   = 0;
    int op_alt_bits_cnt   = 0;
    int op_single_bit_cnt = 0;

    // 5. Integration & Reset coverage
    bit [6:0] integ_ops_seen = 7'b0; // bits: ADD SUB AND ORR LDR STR BEQ
    int integ_instr_cnt      = 0;
    int reset_check_cnt      = 0;
    int midrun_reset_cnt     = 0;

    initial begin
        for (int i = 0; i < 256; i++) begin
            mem_addr_read_cnt[i]  = 0;
            mem_addr_write_cnt[i] = 0;
        end
    end

    task automatic record_reset(input bit is_midrun);
        reset_check_cnt++;
        if (is_midrun)
            midrun_reset_cnt++;
    endtask

    function automatic bit is_single_bit(input logic [31:0] v);
        return (v != 32'b0) && ((v & (v - 32'd1)) == 32'b0);
    endfunction

    always @(posedge exp_valid) begin
        instr_kind_e kind;
        logic [7:0]  widx;
        kind = classify_instr(mon_txn.instr);

        case (kind)
            OP_ADD: add_cnt++;
            OP_SUB: sub_cnt++;
            OP_AND: and_cnt++;
            OP_ORR: orr_cnt++;
            OP_LDR: ldr_cnt++;
            OP_STR: str_cnt++;
            OP_BEQ: beq_cnt++;
            OP_B:   b_cnt++;
            default: ;
        endcase

        // Branch coverage
        if (kind == OP_BEQ) begin
            if (mon_txn.pc_src) beq_taken_cnt++;
            else                beq_not_taken_cnt++;

            if (mon_txn.instr[23]) beq_backward_cnt++;
            else                   beq_forward_cnt++;
        end

        // Memory coverage
        if ((kind == OP_LDR || kind == OP_STR) && mon_txn.cond_ex) begin
            widx = mon_txn.alu_result[9:2];
            if (mem_addr_read_cnt[widx] == 0 && mem_addr_write_cnt[widx] == 0)
                mem_unique_addrs++;

            if (kind == OP_STR) begin
                if (mem_addr_write_cnt[widx] > 0)
                    mem_overwrite_cnt++;
                mem_addr_write_cnt[widx]++;
                if (mon_txn.write_data == 32'h00000000) mem_zero_data_cnt++;
                else                                    mem_nonzero_cnt++;
            end else begin
                if (mem_addr_write_cnt[widx] > 0)
                    mem_raw_cnt++;
                mem_addr_read_cnt[widx]++;
                if (mon_txn.read_data == 32'h00000000) mem_zero_data_cnt++;
                else                                   mem_nonzero_cnt++;
            end
        end

        // Operand coverage for DP instructions
        if (kind inside {OP_ADD, OP_SUB, OP_AND, OP_ORR}) begin
            if (mon_txn.src_a == 32'b0 || mon_txn.src_b == 32'b0)
                op_zero_cnt++;
            if (mon_txn.src_a == mon_txn.src_b)
                op_equal_cnt++;
            else
                op_unequal_cnt++;

            if ($signed(mon_txn.src_a) > 0 || $signed(mon_txn.src_b) > 0)
                op_pos_cnt++;
            if ($signed(mon_txn.src_a) < 0 || $signed(mon_txn.src_b) < 0)
                op_neg_cnt++;

            if (mon_txn.src_a inside {32'h7FFFFFFF, 32'h80000000, 32'hFFFFFFFF} ||
                mon_txn.src_b inside {32'h7FFFFFFF, 32'h80000000, 32'hFFFFFFFF})
                op_boundary_cnt++;

            if (mon_txn.src_a == 32'hFFFFFFFF || mon_txn.src_b == 32'hFFFFFFFF)
                op_all_ones_cnt++;
            if (mon_txn.src_a inside {32'hAAAAAAAA, 32'h55555555} ||
                mon_txn.src_b inside {32'hAAAAAAAA, 32'h55555555})
                op_alt_bits_cnt++;
            if (is_single_bit(mon_txn.src_a) || is_single_bit(mon_txn.src_b))
                op_single_bit_cnt++;
        end

        // Integration test (test_id == 4'd5)
        if (mon_txn.test_id == 4'd5) begin
            integ_instr_cnt++;
            case (kind)
                OP_ADD: integ_ops_seen[0] = 1'b1;
                OP_SUB: integ_ops_seen[1] = 1'b1;
                OP_AND: integ_ops_seen[2] = 1'b1;
                OP_ORR: integ_ops_seen[3] = 1'b1;
                OP_LDR: integ_ops_seen[4] = 1'b1;
                OP_STR: integ_ops_seen[5] = 1'b1;
                OP_BEQ: integ_ops_seen[6] = 1'b1;
                default: ;
            endcase
        end
    end

    task automatic write_report(input string filepath);
        int fd;
        bit cov_instr, cov_branch, cov_mem, cov_op, cov_integ, cov_all;

        cov_instr  = (add_cnt > 0) && (sub_cnt > 0) && (and_cnt > 0) && (orr_cnt > 0) &&
                     (ldr_cnt > 0) && (str_cnt > 0) && (beq_cnt > 0);
        cov_branch = (beq_taken_cnt > 0) && (beq_not_taken_cnt > 0);
        cov_mem    = (ldr_cnt > 0) && (str_cnt > 0) && (mem_unique_addrs >= 2) &&
                     (mem_overwrite_cnt > 0) && (mem_raw_cnt > 0) &&
                     (mem_zero_data_cnt > 0) && (mem_nonzero_cnt > 0);
        cov_op     = (op_zero_cnt > 0) && (op_equal_cnt > 0) && (op_unequal_cnt > 0) &&
                     (op_pos_cnt > 0) && (op_neg_cnt > 0) && (op_boundary_cnt > 0) &&
                     (op_all_ones_cnt > 0) && (op_alt_bits_cnt > 0) && (op_single_bit_cnt > 0);
        cov_integ  = (integ_ops_seen == 7'b1111111) && (reset_check_cnt >= 2) && (midrun_reset_cnt >= 1);
        cov_all    = cov_instr && cov_branch && cov_mem && cov_op && cov_integ;

        fd = $fopen(filepath, "w");
        if (fd == 0)
            $fatal(1, "Coverage: cannot open %s", filepath);

        $fwrite(fd, "========================================================================\n");
        $fwrite(fd, "         ARM SINGLE-CYCLE PROCESSOR - FUNCTIONAL COVERAGE SUMMARY       \n");
        $fwrite(fd, "========================================================================\n\n");

        $fwrite(fd, "1. INSTRUCTION COVERAGE : %s (7/7 required instructions executed)\n", cov_instr ? "PASS" : "FAIL");
        $fwrite(fd, "   - ADD : %0d\n", add_cnt);
        $fwrite(fd, "   - SUB : %0d\n", sub_cnt);
        $fwrite(fd, "   - AND : %0d\n", and_cnt);
        $fwrite(fd, "   - ORR : %0d\n", orr_cnt);
        $fwrite(fd, "   - LDR : %0d\n", ldr_cnt);
        $fwrite(fd, "   - STR : %0d\n", str_cnt);
        $fwrite(fd, "   - BEQ : %0d\n", beq_cnt);
        $fwrite(fd, "   - B   : %0d (halt / unconditional)\n\n", b_cnt);

        $fwrite(fd, "2. BRANCH COVERAGE      : %s\n", cov_branch ? "PASS" : "FAIL");
        $fwrite(fd, "   - BEQ Taken          : %0d\n", beq_taken_cnt);
        $fwrite(fd, "   - BEQ Not-Taken      : %0d\n", beq_not_taken_cnt);
        $fwrite(fd, "   - BEQ Forward Jump   : %0d\n", beq_forward_cnt);
        $fwrite(fd, "   - BEQ Backward Jump  : %0d\n\n", beq_backward_cnt);

        $fwrite(fd, "3. MEMORY COVERAGE      : %s\n", cov_mem ? "PASS" : "FAIL");
        $fwrite(fd, "   - Unique Word Addrs  : %0d\n", mem_unique_addrs);
        $fwrite(fd, "   - Total LDR / STR    : %0d / %0d\n", ldr_cnt, str_cnt);
        $fwrite(fd, "   - Address Overwrites : %0d\n", mem_overwrite_cnt);
        $fwrite(fd, "   - Read-After-Write   : %0d\n", mem_raw_cnt);
        $fwrite(fd, "   - Zero / Non-Zero    : %0d / %0d\n\n", mem_zero_data_cnt, mem_nonzero_cnt);

        $fwrite(fd, "4. OPERAND COVERAGE     : %s\n", cov_op ? "PASS" : "FAIL");
        $fwrite(fd, "   - Zero Operands      : %0d\n", op_zero_cnt);
        $fwrite(fd, "   - Equal / Unequal    : %0d / %0d\n", op_equal_cnt, op_unequal_cnt);
        $fwrite(fd, "   - Positive / Negative: %0d / %0d\n", op_pos_cnt, op_neg_cnt);
        $fwrite(fd, "   - Boundary Values    : %0d (0x7FFFFFFF / 0x80000000 / 0xFFFFFFFF)\n", op_boundary_cnt);
        $fwrite(fd, "   - All-Ones Pattern   : %0d\n", op_all_ones_cnt);
        $fwrite(fd, "   - Alternating Bits   : %0d (0xAAAAAAAA / 0x55555555)\n", op_alt_bits_cnt);
        $fwrite(fd, "   - Single-Bit Masks   : %0d\n\n", op_single_bit_cnt);

        $fwrite(fd, "5. INTEGRATION & RESET  : %s\n", cov_integ ? "PASS" : "FAIL");
        $fwrite(fd, "   - Integration Instr  : %0d (7-instr mask = %07b)\n", integ_instr_cnt, integ_ops_seen);
        $fwrite(fd, "   - Reset Checks Total : %0d (Mid-run resets = %0d)\n\n", reset_check_cnt, midrun_reset_cnt);

        $fwrite(fd, "========================================================================\n");
        $fwrite(fd, "OVERALL COVERAGE STATUS : %s (5/5 categories %s)\n",
                cov_all ? "100% PASS" : "INCOMPLETE", cov_all ? "satisfied" : "missing");
        $fwrite(fd, "========================================================================\n");
        $fclose(fd);

        $display("Coverage summary written to %s -> %s", filepath, cov_all ? "100% PASS" : "INCOMPLETE");
    endtask
endmodule
