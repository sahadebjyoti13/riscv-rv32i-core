module custom_mac (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        en,
    input  logic        clr,
    input  logic [31:0] a,
    input  logic [31:0] b,
    output logic [31:0] result
);

    logic [31:0] acc;
    logic [31:0] prod;
    logic [31:0] next_acc;

    assign prod     = a * b;
    assign next_acc = clr ? prod : (acc + prod);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)  acc <= 32'd0;
        else if (en) acc <= next_acc;
    end

    assign result = next_acc;

endmodule
