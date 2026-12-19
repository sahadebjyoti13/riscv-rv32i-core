module riscv_single_cycle (
    input  logic        clk,
    input  logic        rst_n,
    output logic [31:0] pc_out,
    output logic [31:0] alu_result_out
);

    logic [31:0] pc, pc_next, pc_plus4, pc_target;
    logic [31:0] instr;
    logic [31:0] imm_ext;
    logic [31:0] rs1_data, rs2_data, alu_b, alu_result;
    logic [31:0] dmem_rd, result_wb;
    logic        alu_zero;

    // Control signals
    logic        reg_write, alu_src, mem_write, branch, jump, pc_src;
    logic [1:0]  result_src;
    logic [3:0]  alu_ctrl;

    // Program Counter
    assign pc_plus4  = pc + 32'd4;
    assign pc_target = pc + imm_ext;
    assign pc_src    = jump | (branch & ((instr[14:12] == 3'b000) ? alu_zero : ~alu_zero));
    assign pc_next   = pc_src ? pc_target : pc_plus4;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) pc <= 32'd0;
        else        pc <= pc_next;
    end

    // Instruction Memory
    imem u_imem (
        .addr  (pc),
        .instr (instr)
    );

    // Control Unit
    control_unit u_ctrl (
        .opcode     (instr[6:0]),
        .funct3     (instr[14:12]),
        .funct7_5   (instr[30]),
        .reg_write  (reg_write),
        .alu_src    (alu_src),
        .mem_write  (mem_write),
        .result_src (result_src),
        .branch     (branch),
        .jump       (jump),
        .alu_ctrl   (alu_ctrl)
    );

    // Register File
    reg_file #(.BYPASS(1'b0)) u_reg_file (
        .clk      (clk),
        .rst_n    (rst_n),
        .we       (reg_write),
        .rs1_addr (instr[19:15]),
        .rs2_addr (instr[24:20]),
        .rd_addr  (instr[11:7]),
        .rd_data  (result_wb),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data)
    );

    // Immediate Generator
    imm_gen u_imm_gen (
        .instr   (instr),
        .imm_out (imm_ext)
    );

    // ALU
    assign alu_b = alu_src ? imm_ext : rs2_data;
    alu u_alu (
        .a        (rs1_data),
        .b        (alu_b),
        .alu_ctrl (alu_ctrl),
        .result   (alu_result),
        .zero     (alu_zero)
    );

    // Data Memory
    dmem u_dmem (
        .clk  (clk),
        .we   (mem_write),
        .addr (alu_result),
        .wd   (rs2_data),
        .rd   (dmem_rd)
    );

    // Writeback Mux
    always_comb begin
        case (result_src)
            2'b00: result_wb = alu_result;
            2'b01: result_wb = dmem_rd;
            2'b10: result_wb = pc_plus4;
            2'b11: result_wb = imm_ext;
        endcase
    end

    assign pc_out         = pc;
    assign alu_result_out = alu_result;

endmodule
