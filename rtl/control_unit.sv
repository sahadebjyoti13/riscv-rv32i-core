module control_unit (
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic       funct7_5,
    output logic       reg_write,
    output logic       alu_src,
    output logic       mem_write,
    output logic [1:0] result_src,
    output logic       branch,
    output logic       jump,
    output logic [3:0] alu_ctrl
);

    logic [1:0] alu_op;

    always_comb begin
        reg_write  = 1'b0;
        alu_src    = 1'b0;
        mem_write  = 1'b0;
        result_src = 2'b00;
        branch     = 1'b0;
        jump       = 1'b0;
        alu_op     = 2'b00;

        case (opcode)
            7'b0110011: begin // R-type
                reg_write  = 1'b1;
                alu_op     = 2'b10;
            end
            7'b0010011: begin // I-type ALU
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                alu_op     = 2'b10;
            end
            7'b0000011: begin // Load (lw)
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                result_src = 2'b01;
            end
            7'b0100011: begin // Store (sw)
                alu_src    = 1'b1;
                mem_write  = 1'b1;
            end
            7'b1100011: begin // Branch
                branch     = 1'b1;
                alu_op     = 2'b01;
            end
            7'b1101111: begin // JAL
                reg_write  = 1'b1;
                result_src = 2'b10;
                jump       = 1'b1;
            end
            7'b0110111: begin // LUI
                reg_write  = 1'b1;
                result_src = 2'b11;
            end
            7'b0001011: begin // Custom-0 (Hardware MAC Accelerator)
                reg_write  = 1'b1;
            end
            default: ;
        endcase
    end

    always_comb begin
        case (alu_op)
            2'b00: alu_ctrl = 4'b0000;
            2'b01: alu_ctrl = 4'b0001;
            2'b10: begin
                case (funct3)
                    3'b000:  alu_ctrl = (opcode[5] && funct7_5) ? 4'b0001 : 4'b0000;
                    3'b001:  alu_ctrl = 4'b0010;
                    3'b010:  alu_ctrl = 4'b0011;
                    3'b011:  alu_ctrl = 4'b0100;
                    3'b100:  alu_ctrl = 4'b0101;
                    3'b101:  alu_ctrl = funct7_5 ? 4'b0111 : 4'b0110;
                    3'b110:  alu_ctrl = 4'b1000;
                    3'b111:  alu_ctrl = 4'b1001;
                    default: alu_ctrl = 4'b0000;
                endcase
            end
            default: alu_ctrl = 4'b0000;
        endcase
    end

endmodule
