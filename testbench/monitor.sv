`timescale 1ns/1ps
import tb_pkg::*;

module monitor (
    input  logic        clk,
    input  logic        reset,
    input  logic        monitor_en,
    input  logic [3:0]  test_id,
    input  logic [31:0] cycle_num,
    input  logic [31:0] dut_pc,
    input  logic [31:0] dut_instr,
    input  logic [31:0] dut_src_a,
    input  logic [31:0] dut_src_b,
    input  logic [31:0] dut_alu_result,
    input  logic [31:0] dut_write_data,
    input  logic [31:0] dut_read_data,
    input  logic [31:0] dut_result,
    input  logic        dut_reg_write,
    input  logic        dut_mem_write,
    input  logic        dut_pc_src,
    input  logic        dut_cond_ex,
    input  logic [3:0]  dut_flags,
    input  logic [31:0] dut_rf [0:14],
    input  logic [31:0] dut_dmem [0:255],
    output logic        mon_valid,
    output mon_txn_t    mon_txn
);
    mon_txn_t cap;

    initial begin
        mon_valid = 1'b0;
        mon_txn   = '0;
    end

    always @(posedge clk) begin
        if (monitor_en && !reset) begin
            // Sample pre-NBA combinational signals right at rising edge
            cap.cycle_num    = cycle_num;
            cap.test_id      = test_id;
            cap.pc           = dut_pc;
            cap.instr        = dut_instr;
            cap.src_a        = dut_src_a;
            cap.src_b        = dut_src_b;
            cap.alu_result   = dut_alu_result;
            cap.write_data   = dut_write_data;
            cap.read_data    = dut_read_data;
            cap.result       = dut_result;
            cap.rd           = dut_instr[15:12];
            cap.cond         = dut_instr[31:28];
            cap.reg_write    = dut_reg_write;
            cap.mem_write    = dut_mem_write;
            cap.pc_src       = dut_pc_src;
            cap.cond_ex      = dut_cond_ex;
            cap.flags_before = dut_flags;

            // Wait #1 for DUT flip-flops, regfile, and dmem NBA updates to settle
            #1;
            cap.next_pc        = dut_pc;
            cap.flags_after    = dut_flags;
            cap.rd_val_after   = (cap.reg_write && (cap.rd != 4'd15)) ? dut_rf[cap.rd] : 32'h00000000;
            cap.dmem_val_after = cap.mem_write ? dut_dmem[cap.alu_result[9:2]] : 32'h00000000;

            mon_txn   = cap;
            mon_valid = 1'b1;
            #1;
            mon_valid = 1'b0;
        end
    end
endmodule
