package tb_pkg;
    typedef enum logic [3:0] {
        OP_ADD   = 4'd0,
        OP_SUB   = 4'd1,
        OP_AND   = 4'd2,
        OP_ORR   = 4'd3,
        OP_LDR   = 4'd4,
        OP_STR   = 4'd5,
        OP_BEQ   = 4'd6,
        OP_B     = 4'd7,
        OP_OTHER = 4'd8
    } instr_kind_e;

    typedef struct packed {
        logic [31:0]  cycle_num;
        logic [3:0]   test_id;
        logic [31:0]  pc;
        logic [31:0]  instr;
        logic [31:0]  next_pc;
        logic [31:0]  src_a;
        logic [31:0]  src_b;
        logic [31:0]  alu_result;
        logic [31:0]  write_data;
        logic [31:0]  read_data;
        logic [31:0]  result;
        logic [3:0]   rd;
        logic [3:0]   cond;
        logic         reg_write;
        logic         mem_write;
        logic         pc_src;
        logic         cond_ex;
        logic [3:0]   flags_before;
        logic [3:0]   flags_after;
        logic [31:0]  rd_val_after;
        logic [31:0]  dmem_val_after;
    } mon_txn_t;

    typedef struct packed {
        logic [31:0]  pc;
        logic [31:0]  next_pc;
        logic [31:0]  alu_result;
        logic [31:0]  write_data;
        logic [31:0]  read_data;
        logic [31:0]  result;
        logic [3:0]   rd;
        logic         reg_write;
        logic         mem_write;
        logic         pc_src;
        logic         cond_ex;
        logic [3:0]   flags_after;
        logic [31:0]  rd_val_after;
        logic [31:0]  dmem_val_after;
    } exp_txn_t;

    function automatic instr_kind_e classify_instr(input logic [31:0] instr);
        logic [1:0] op;
        logic [5:0] funct;
        logic [3:0] cond;
        cond  = instr[31:28];
        op    = instr[27:26];
        funct = instr[25:20];
        case (op)
            2'b00: begin
                case (funct[4:1])
                    4'b0100: return OP_ADD;
                    4'b0010: return OP_SUB;
                    4'b0000: return OP_AND;
                    4'b1100: return OP_ORR;
                    default: return OP_OTHER;
                endcase
            end
            2'b01: begin
                if (funct[0]) return OP_LDR;
                else          return OP_STR;
            end
            2'b10: begin
                if (cond == 4'b0000) return OP_BEQ;
                else                 return OP_B;
            end
            default: return OP_OTHER;
        endcase
    endfunction

    function automatic string instr_name(input instr_kind_e k);
        case (k)
            OP_ADD:   return "ADD";
            OP_SUB:   return "SUB";
            OP_AND:   return "AND";
            OP_ORR:   return "ORR";
            OP_LDR:   return "LDR";
            OP_STR:   return "STR";
            OP_BEQ:   return "BEQ";
            OP_B:     return "B  ";
            default:  return "OTH";
        endcase
    endfunction
endpackage
