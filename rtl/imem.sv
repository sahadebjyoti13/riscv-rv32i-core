module imem #(
    parameter MEM_FILE = "program.hex"
) (
    /* verilator lint_off UNUSEDSIGNAL */
    input  logic [31:0] addr,
    /* verilator lint_on UNUSEDSIGNAL */
    output logic [31:0] instr
);

    logic [31:0] mem [0:255];

    initial begin
        for (int i = 0; i < 256; i++) mem[i] = 32'h00000013; // NOP (addi x0, x0, 0)
        $readmemh(MEM_FILE, mem);
    end

    assign instr = mem[addr[9:2]];

endmodule
