module hazard_unit (
    // Decode stage source registers
    input  logic [4:0] rs1_d,
    input  logic [4:0] rs2_d,
    // Execute stage registers & control
    input  logic [4:0] rs1_e,
    input  logic [4:0] rs2_e,
    input  logic [4:0] rd_e,
    input  logic [1:0] result_src_e,
    input  logic       pc_src_e,
    // Memory stage registers & control
    input  logic [4:0] rd_m,
    input  logic       reg_write_m,
    // Writeback stage registers & control
    input  logic [4:0] rd_w,
    input  logic       reg_write_w,
    // Outputs: Forwarding, Stalling, Flushing
    output logic [1:0] forward_a_e,
    output logic [1:0] forward_b_e,
    output logic       stall_f,
    output logic       stall_d,
    output logic       flush_d,
    output logic       flush_e
);

    logic lw_stall;

    // 1. Data Forwarding (EX/MEM has priority over MEM/WB)
    always_comb begin
        if (reg_write_m && (rd_m != 5'd0) && (rd_m == rs1_e))
            forward_a_e = 2'b10; // Forward from MEM stage
        else if (reg_write_w && (rd_w != 5'd0) && (rd_w == rs1_e))
            forward_a_e = 2'b01; // Forward from WB stage
        else
            forward_a_e = 2'b00; // No forwarding

        if (reg_write_m && (rd_m != 5'd0) && (rd_m == rs2_e))
            forward_b_e = 2'b10;
        else if (reg_write_w && (rd_w != 5'd0) && (rd_w == rs2_e))
            forward_b_e = 2'b01;
        else
            forward_b_e = 2'b00;
    end

    // 2. Load-Use Hazard Detection (Stall 1 cycle)
    assign lw_stall = (result_src_e == 2'b01) && (rd_e != 5'd0) &&
                      ((rd_e == rs1_d) || (rd_e == rs2_d));

    assign stall_f = lw_stall;
    assign stall_d = lw_stall;

    // 3. Control Hazard (Branch/Jump Flush) + Bubble Injection
    assign flush_d = pc_src_e;
    assign flush_e = lw_stall | pc_src_e;

endmodule
