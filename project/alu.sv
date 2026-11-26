module alu (
    input  logic [31:0] a, b,
    input  logic [1:0]  ALUControl,
    output logic [31:0] Result,
    output logic [3:0]  ALUFlags
);
    logic        neg, zero, carry, overflow;
    logic [31:0] condinvb;
    logic [31:0] sum;
    logic        cout;

    assign condinvb = ALUControl[0] ? ~b : b;
    assign {cout, sum} = {1'b0, a} + {1'b0, condinvb} + {32'b0, ALUControl[0]};

    always_comb
        case (ALUControl[1:0])
            2'b00:   Result = sum;      // ADD
            2'b01:   Result = sum;      // SUB
            2'b10:   Result = a & b;    // AND
            2'b11:   Result = a | b;    // ORR
            default: Result = 32'bx;
        endcase

    assign neg      = Result[31];
    assign zero     = (Result == 32'b0);
    assign carry    = (~ALUControl[1]) & cout;
    assign overflow = (~ALUControl[1]) & ~(a[31] ^ b[31] ^ ALUControl[0]) & (a[31] ^ sum[31]);
    assign ALUFlags = {neg, zero, carry, overflow};
endmodule
