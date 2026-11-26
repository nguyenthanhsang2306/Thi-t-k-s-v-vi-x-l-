`timescale 1ns/1ps
import tb_pkg::*;

module reference_model (
    input  logic         mon_valid,
    input  var mon_txn_t mon_txn,
    output logic         exp_valid,
    output exp_txn_t     exp_txn
);
    logic [31:0] ref_pc;
    logic [31:0] ref_rf       [0:14];
    bit          ref_rf_valid [0:14];
    logic [3:0]  ref_flags;
    logic [31:0] ref_dmem     [0:255];

    initial begin
        exp_valid = 1'b0;
        exp_txn   = '0;
        clear_all();
    end

    task automatic clear_all();
        ref_pc    = 32'h00000000;
        ref_flags = 4'b0000;
        for (int i = 0; i < 15; i++) begin
            ref_rf[i]       = 32'h00000000;
            ref_rf_valid[i] = 1'b0;
        end
        for (int i = 0; i < 256; i++)
            ref_dmem[i] = 32'h00000000;
    endtask

    task automatic reset_cpu();
        ref_pc    = 32'h00000000;
        ref_flags = 4'b0000;
    endtask

    task automatic load_dmem(input string filename);
        for (int i = 0; i < 256; i++)
            ref_dmem[i] = 32'h00000000;
        if (filename != "")
            $readmemh(filename, ref_dmem);
    endtask

    function automatic logic eval_cond(input logic [3:0] cond, input logic [3:0] flags);
        logic n, z, c, v, ge;
        {n, z, c, v} = flags;
        ge = (n == v);
        case (cond)
            4'b0000: return z;
            4'b0001: return ~z;
            4'b0010: return c;
            4'b0011: return ~c;
            4'b0100: return n;
            4'b0101: return ~n;
            4'b0110: return v;
            4'b0111: return ~v;
            4'b1000: return c & ~z;
            4'b1001: return ~(c & ~z);
            4'b1010: return ge;
            4'b1011: return ~ge;
            4'b1100: return ~z & ge;
            4'b1101: return ~(~z & ge);
            4'b1110: return 1'b1;
            default: return 1'b0;
        endcase
    endfunction

    task automatic step(input logic [31:0] instr, output exp_txn_t out_txn);
        logic [3:0]  cond, rn, rd, rm;
        logic [1:0]  op, reg_src, imm_src, alu_ctrl, flag_w;
        logic [5:0]  funct;
        logic        alu_src, mem_to_reg, reg_w, mem_w, branch_sig, alu_op, pcs;
        logic [3:0]  ra1, ra2;
        logic [31:0] src_a, write_data, ext_imm, src_b;
        logic [31:0] condinvb, sum, alu_res, read_data, result, next_pc;
        logic        cout;
        logic [3:0]  alu_flags;
        logic        cond_ex, reg_write_ex, mem_write_ex, pc_src_ex;
        logic [1:0]  flag_write_ex;

        cond  = instr[31:28];
        op    = instr[27:26];
        funct = instr[25:20];
        rn    = instr[19:16];
        rd    = instr[15:12];
        rm    = instr[3:0];

        // Control decode matching ARM Single-Cycle ISA specification
        case (op)
            2'b00: begin
                reg_src    = 2'b00;
                imm_src    = 2'b00;
                alu_src    = funct[5];
                mem_to_reg = 1'b0;
                reg_w      = 1'b1;
                mem_w      = 1'b0;
                branch_sig = 1'b0;
                alu_op     = 1'b1;
            end
            2'b01: begin
                if (funct[0]) begin // LDR
                    reg_src    = 2'b00;
                    imm_src    = 2'b01;
                    alu_src    = 1'b1;
                    mem_to_reg = 1'b1;
                    reg_w      = 1'b1;
                    mem_w      = 1'b0;
                    branch_sig = 1'b0;
                    alu_op     = 1'b0;
                end else begin      // STR
                    reg_src    = 2'b10;
                    imm_src    = 2'b01;
                    alu_src    = 1'b1;
                    mem_to_reg = 1'b0;
                    reg_w      = 1'b0;
                    mem_w      = 1'b1;
                    branch_sig = 1'b0;
                    alu_op     = 1'b0;
                end
            end
            2'b10: begin // B / BEQ
                reg_src    = 2'b01;
                imm_src    = 2'b10;
                alu_src    = 1'b1;
                mem_to_reg = 1'b0;
                reg_w      = 1'b0;
                mem_w      = 1'b0;
                branch_sig = 1'b1;
                alu_op     = 1'b0;
            end
            default: begin
                {reg_src, imm_src, alu_src, mem_to_reg, reg_w, mem_w, branch_sig, alu_op} = '0;
            end
        endcase

        if (alu_op) begin
            case (funct[4:1])
                4'b0100: alu_ctrl = 2'b00; // ADD
                4'b0010: alu_ctrl = 2'b01; // SUB
                4'b0000: alu_ctrl = 2'b10; // AND
                4'b1100: alu_ctrl = 2'b11; // ORR
                default: alu_ctrl = 2'b00;
            endcase
            flag_w[1] = funct[0];
            flag_w[0] = funct[0] & ((alu_ctrl == 2'b00) || (alu_ctrl == 2'b01));
        end else begin
            alu_ctrl = 2'b00;
            flag_w   = 2'b00;
        end

        pcs = ((rd == 4'b1111) & reg_w) | branch_sig;

        ra1 = reg_src[0] ? 4'd15 : rn;
        ra2 = reg_src[1] ? rd    : rm;

        src_a      = (ra1 == 4'd15) ? (ref_pc + 32'd8) : ref_rf[ra1];
        write_data = (ra2 == 4'd15) ? (ref_pc + 32'd8) : ref_rf[ra2];

        case (imm_src)
            2'b00:   ext_imm = {24'b0, instr[7:0]};
            2'b01:   ext_imm = {20'b0, instr[11:0]};
            2'b10:   ext_imm = {{6{instr[23]}}, instr[23:0], 2'b00};
            default: ext_imm = 32'b0;
        endcase

        src_b = alu_src ? ext_imm : write_data;

        condinvb = alu_ctrl[0] ? ~src_b : src_b;
        {cout, sum} = {1'b0, src_a} + {1'b0, condinvb} + {32'b0, alu_ctrl[0]};
        case (alu_ctrl)
            2'b00, 2'b01: alu_res = sum;
            2'b10:        alu_res = src_a & src_b;
            2'b11:        alu_res = src_a | src_b;
        endcase

        alu_flags[3] = alu_res[31];
        alu_flags[2] = (alu_res == 32'b0);
        alu_flags[1] = (~alu_ctrl[1]) & cout;
        alu_flags[0] = (~alu_ctrl[1]) & ~(src_a[31] ^ src_b[31] ^ alu_ctrl[0]) & (src_a[31] ^ sum[31]);

        read_data = ref_dmem[alu_res[9:2]];
        result    = mem_to_reg ? read_data : alu_res;

        cond_ex       = eval_cond(cond, ref_flags);
        flag_write_ex = flag_w & {2{cond_ex}};
        reg_write_ex  = reg_w  & cond_ex;
        mem_write_ex  = mem_w  & cond_ex;
        pc_src_ex     = pcs    & cond_ex;

        out_txn.pc             = ref_pc;
        out_txn.alu_result     = alu_res;
        out_txn.write_data     = write_data;
        out_txn.read_data      = read_data;
        out_txn.result         = result;
        out_txn.rd             = rd;
        out_txn.reg_write      = reg_write_ex;
        out_txn.mem_write      = mem_write_ex;
        out_txn.pc_src         = pc_src_ex;
        out_txn.cond_ex        = cond_ex;

        // Update architectural state
        if (flag_write_ex[1]) ref_flags[3:2] = alu_flags[3:2];
        if (flag_write_ex[0]) ref_flags[1:0] = alu_flags[1:0];

        if (reg_write_ex && (rd != 4'd15)) begin
            ref_rf[rd]       = result;
            ref_rf_valid[rd] = 1'b1;
        end
        if (mem_write_ex)
            ref_dmem[alu_res[9:2]] = write_data;

        next_pc = pc_src_ex ? result : (ref_pc + 32'd4);
        ref_pc  = next_pc;

        out_txn.next_pc        = next_pc;
        out_txn.flags_after    = ref_flags;
        out_txn.rd_val_after   = (reg_write_ex && (rd != 4'd15)) ? ref_rf[rd] : 32'h00000000;
        out_txn.dmem_val_after = mem_write_ex ? ref_dmem[alu_res[9:2]] : 32'h00000000;
    endtask

    always @(posedge mon_valid) begin
        step(mon_txn.instr, exp_txn);
        exp_valid = 1'b1;
        #1;
        exp_valid = 1'b0;
    end
endmodule
