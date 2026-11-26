module top #(
    parameter int    MEM_DEPTH = 256,
    parameter string IMEM_FILE = ""
)(
    input  logic        clk, reset,
    output logic [31:0] WriteData, DataAdr,
    output logic        MemWrite
);
    logic [31:0] PC, Instr, ReadData;

    arm arm_core(clk, reset, PC, Instr, MemWrite, DataAdr, WriteData, ReadData);
    imem #(.DEPTH(MEM_DEPTH), .MEMFILE(IMEM_FILE)) imem(PC, Instr);
    dmem #(.DEPTH(MEM_DEPTH)) dmem(clk, MemWrite, DataAdr, WriteData, ReadData);
endmodule
