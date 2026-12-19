module dmem (
    input  logic        clk,
    input  logic        we,
    /* verilator lint_off UNUSEDSIGNAL */
    input  logic [31:0] addr,
    /* verilator lint_on UNUSEDSIGNAL */
    input  logic [31:0] wd,
    output logic [31:0] rd
);

    logic [31:0] mem [0:255];

    always_ff @(posedge clk) begin
        if (we) begin
            mem[addr[9:2]] <= wd;
        end
    end

    assign rd = mem[addr[9:2]];

endmodule
