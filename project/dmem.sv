module dmem #(
    parameter int DEPTH = 256
)(
    input  logic        clk, we,
    input  logic [31:0] a, wd,
    output logic [31:0] rd
);
    localparam int AW = $clog2(DEPTH);
    logic [31:0] RAM [0:DEPTH-1];

    initial begin
        for (int i = 0; i < DEPTH; i++)
            RAM[i] = 32'h00000000;
    end

    assign rd = RAM[a[AW+1:2]]; // word aligned

    always_ff @(posedge clk)
        if (we)
            RAM[a[AW+1:2]] <= wd;
endmodule
