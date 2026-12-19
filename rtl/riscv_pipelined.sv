module riscv_pipelined #(
    parameter MEM_FILE = "program_hazards.hex"
) (
    input  logic        clk,
    input  logic        rst_n,
    output logic [31:0] pc_out,
    output logic [31:0] alu_result_out
);

    logic [1:0] forward_a_e, forward_b_e;
    logic       stall_f, stall_d, flush_d, flush_e;

    // Stage 1: IF
    logic [31:0] pc_f, pc_next_f, pc_plus4_f, instr_f;
    logic        pc_src_e;
    logic [31:0] pc_target_e;

    assign pc_plus4_f = pc_f + 32'd4;
    assign pc_next_f  = pc_src_e ? pc_target_e : pc_plus4_f;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)        pc_f <= 32'd0;
        else if (!stall_f) pc_f <= pc_next_f;
    end

    imem #(.MEM_FILE(MEM_FILE)) u_imem (
        .addr  (pc_f),
        .instr (instr_f)
    );

    // IF/ID Register
    logic [31:0] if_id_pc, if_id_pc_plus4, if_id_instr;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush_d) begin
            if_id_pc       <= 32'd0;
            if_id_pc_plus4 <= 32'd0;
            if_id_instr    <= 32'h00000013;
        end else if (!stall_d) begin
            if_id_pc       <= pc_f;
            if_id_pc_plus4 <= pc_plus4_f;
            if_id_instr    <= instr_f;
        end
    end

    // Stage 2: ID
    logic        reg_write_d, alu_src_d, mem_write_d, branch_d, jump_d;
    logic [1:0]  result_src_d;
    logic [3:0]  alu_ctrl_d;
    logic [31:0] rs1_data_d, rs2_data_d, imm_ext_d;
    logic [4:0]  rs1_d, rs2_d, rd_d;
    logic        custom_mac_d;

    assign rs1_d        = if_id_instr[19:15];
    assign rs2_d        = if_id_instr[24:20];
    assign rd_d         = if_id_instr[11:7];
    assign custom_mac_d = (if_id_instr[6:0] == 7'b0001011);

    logic        mem_wb_reg_write;
    logic [4:0]  mem_wb_rd;
    logic [31:0] result_w;

    control_unit u_ctrl (
        .opcode     (if_id_instr[6:0]),
        .funct3     (if_id_instr[14:12]),
        .funct7_5   (if_id_instr[30]),
        .reg_write  (reg_write_d),
        .alu_src    (alu_src_d),
        .mem_write  (mem_write_d),
        .result_src (result_src_d),
        .branch     (branch_d),
        .jump       (jump_d),
        .alu_ctrl   (alu_ctrl_d)
    );

    reg_file u_reg_file (
        .clk      (clk),
        .rst_n    (rst_n),
        .we       (mem_wb_reg_write),
        .rs1_addr (rs1_d),
        .rs2_addr (rs2_d),
        .rd_addr  (mem_wb_rd),
        .rd_data  (result_w),
        .rs1_data (rs1_data_d),
        .rs2_data (rs2_data_d)
    );

    imm_gen u_imm_gen (
        .instr   (if_id_instr),
        .imm_out (imm_ext_d)
    );

    // ID/EX Register
    logic        id_ex_reg_write, id_ex_alu_src, id_ex_mem_write, id_ex_branch, id_ex_jump;
    logic        id_ex_custom_mac;
    logic [1:0]  id_ex_result_src;
    logic [3:0]  id_ex_alu_ctrl;
    logic [31:0] id_ex_pc, id_ex_pc_plus4, id_ex_rs1_data, id_ex_rs2_data, id_ex_imm_ext;
    logic [4:0]  id_ex_rs1, id_ex_rs2, id_ex_rd;
    logic [2:0]  id_ex_funct3;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush_e) begin
            id_ex_reg_write  <= 1'b0;
            id_ex_alu_src    <= 1'b0;
            id_ex_mem_write  <= 1'b0;
            id_ex_result_src <= 2'b00;
            id_ex_branch     <= 1'b0;
            id_ex_jump       <= 1'b0;
            id_ex_custom_mac <= 1'b0;
            id_ex_alu_ctrl   <= 4'b0000;
            id_ex_pc         <= 32'd0;
            id_ex_pc_plus4   <= 32'd0;
            id_ex_rs1_data   <= 32'd0;
            id_ex_rs2_data   <= 32'd0;
            id_ex_imm_ext    <= 32'd0;
            id_ex_rs1        <= 5'd0;
            id_ex_rs2        <= 5'd0;
            id_ex_rd         <= 5'd0;
            id_ex_funct3     <= 3'd0;
        end else begin
            id_ex_reg_write  <= reg_write_d;
            id_ex_alu_src    <= alu_src_d;
            id_ex_mem_write  <= mem_write_d;
            id_ex_result_src <= result_src_d;
            id_ex_branch     <= branch_d;
            id_ex_jump       <= jump_d;
            id_ex_custom_mac <= custom_mac_d;
            id_ex_alu_ctrl   <= alu_ctrl_d;
            id_ex_pc         <= if_id_pc;
            id_ex_pc_plus4   <= if_id_pc_plus4;
            id_ex_rs1_data   <= rs1_data_d;
            id_ex_rs2_data   <= rs2_data_d;
            id_ex_imm_ext    <= imm_ext_d;
            id_ex_rs1        <= rs1_d;
            id_ex_rs2        <= rs2_d;
            id_ex_rd         <= rd_d;
            id_ex_funct3     <= if_id_instr[14:12];
        end
    end

    // Stage 3: EX (ALU + Custom MAC Accelerator)
    logic [31:0] src_a_e, write_data_e, alu_b_e, alu_result_e, mac_result_e, ex_result_e;
    logic        alu_zero_e;
    logic [31:0] ex_mem_alu_result;

    always_comb begin
        case (forward_a_e)
            2'b00:   src_a_e = id_ex_rs1_data;
            2'b01:   src_a_e = result_w;
            2'b10:   src_a_e = ex_mem_alu_result;
            default: src_a_e = id_ex_rs1_data;
        endcase

        case (forward_b_e)
            2'b00:   write_data_e = id_ex_rs2_data;
            2'b01:   write_data_e = result_w;
            2'b10:   write_data_e = ex_mem_alu_result;
            default: write_data_e = id_ex_rs2_data;
        endcase
    end

    assign alu_b_e     = id_ex_alu_src ? id_ex_imm_ext : write_data_e;
    assign pc_target_e = id_ex_pc + id_ex_imm_ext;
    assign pc_src_e    = id_ex_jump | (id_ex_branch & ((id_ex_funct3 == 3'b000) ? alu_zero_e : ~alu_zero_e));

    alu u_alu (
        .a        (src_a_e),
        .b        (alu_b_e),
        .alu_ctrl (id_ex_alu_ctrl),
        .result   (alu_result_e),
        .zero     (alu_zero_e)
    );

    custom_mac u_mac (
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (id_ex_custom_mac),
        .clr    (id_ex_funct3 == 3'b001),
        .a      (src_a_e),
        .b      (write_data_e),
        .result (mac_result_e)
    );

    assign ex_result_e = id_ex_custom_mac ? mac_result_e : alu_result_e;

    // EX/MEM Register
    logic        ex_mem_reg_write, ex_mem_mem_write;
    logic [1:0]  ex_mem_result_src;
    logic [31:0] ex_mem_write_data, ex_mem_pc_plus4, ex_mem_imm_ext;
    logic [4:0]  ex_mem_rd;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ex_mem_reg_write  <= 1'b0;
            ex_mem_mem_write  <= 1'b0;
            ex_mem_result_src <= 2'b00;
            ex_mem_alu_result <= 32'd0;
            ex_mem_write_data <= 32'd0;
            ex_mem_pc_plus4   <= 32'd0;
            ex_mem_imm_ext    <= 32'd0;
            ex_mem_rd         <= 5'd0;
        end else begin
            ex_mem_reg_write  <= id_ex_reg_write;
            ex_mem_mem_write  <= id_ex_mem_write;
            ex_mem_result_src <= id_ex_result_src;
            ex_mem_alu_result <= ex_result_e;
            ex_mem_write_data <= write_data_e;
            ex_mem_pc_plus4   <= id_ex_pc_plus4;
            ex_mem_imm_ext    <= id_ex_imm_ext;
            ex_mem_rd         <= id_ex_rd;
        end
    end

    // Stage 4: MEM
    logic [31:0] dmem_rd_m;

    dmem u_dmem (
        .clk  (clk),
        .we   (ex_mem_mem_write),
        .addr (ex_mem_alu_result),
        .wd   (ex_mem_write_data),
        .rd   (dmem_rd_m)
    );

    // MEM/WB Register
    logic [1:0]  mem_wb_result_src;
    logic [31:0] mem_wb_alu_result, mem_wb_dmem_rd, mem_wb_pc_plus4, mem_wb_imm_ext;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mem_wb_reg_write  <= 1'b0;
            mem_wb_result_src <= 2'b00;
            mem_wb_alu_result <= 32'd0;
            mem_wb_dmem_rd    <= 32'd0;
            mem_wb_pc_plus4   <= 32'd0;
            mem_wb_imm_ext    <= 32'd0;
            mem_wb_rd         <= 5'd0;
        end else begin
            mem_wb_reg_write  <= ex_mem_reg_write;
            mem_wb_result_src <= ex_mem_result_src;
            mem_wb_alu_result <= ex_mem_alu_result;
            mem_wb_dmem_rd    <= dmem_rd_m;
            mem_wb_pc_plus4   <= ex_mem_pc_plus4;
            mem_wb_imm_ext    <= ex_mem_imm_ext;
            mem_wb_rd         <= ex_mem_rd;
        end
    end

    // Stage 5: WB
    always_comb begin
        case (mem_wb_result_src)
            2'b00: result_w = mem_wb_alu_result;
            2'b01: result_w = mem_wb_dmem_rd;
            2'b10: result_w = mem_wb_pc_plus4;
            2'b11: result_w = mem_wb_imm_ext;
        endcase
    end

    // Hazard Detection & Forwarding Unit
    hazard_unit u_hazard (
        .rs1_d        (rs1_d),
        .rs2_d        (rs2_d),
        .rs1_e        (id_ex_rs1),
        .rs2_e        (id_ex_rs2),
        .rd_e         (id_ex_rd),
        .result_src_e (id_ex_result_src),
        .pc_src_e     (pc_src_e),
        .rd_m         (ex_mem_rd),
        .reg_write_m  (ex_mem_reg_write),
        .rd_w         (mem_wb_rd),
        .reg_write_w  (mem_wb_reg_write),
        .forward_a_e  (forward_a_e),
        .forward_b_e  (forward_b_e),
        .stall_f      (stall_f),
        .stall_d      (stall_d),
        .flush_d      (flush_d),
        .flush_e      (flush_e)
    );

    assign pc_out         = pc_f;
    assign alu_result_out = ex_result_e;

endmodule
