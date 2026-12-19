`include "rvbl2_defines.vh"

module IMM_EXT_RV32 (
    input  wire [31:0] i_Instruction,
    output reg  [31:0] o_Immediate
);

    wire [6:0] opcode = i_Instruction[6:0];
    wire [31:0] inst   = i_Instruction;

    always @(*) begin
        case (opcode)
            // Tipo I
            `c_OP_IMM,
            `c_OP_LOAD,
            `c_OP_JALR:   o_Immediate = {{20{inst[31]}}, inst[31:20]};

            // Tipo S
            `c_OP_STORE:  o_Immediate = {{20{inst[31]}}, inst[31:25], inst[11:7]};

            // Tipo B
            `c_OP_BRANCH: o_Immediate = {{19{inst[31]}}, inst[31], inst[7],
                                       inst[30:25], inst[11:8], 1'b0};

            // Tipo U
            `c_OP_LUI,
            `c_OP_AUIPC:  o_Immediate = {inst[31:12], 12'b0};

            // Tipo J
            `c_OP_JAL:    o_Immediate = {{11{inst[31]}}, inst[31], inst[19:12],
                                       inst[20], inst[30:21], 1'b0};

            // Opcode não reconhecido
            default:      o_Immediate = 32'b0;
        endcase
    end

endmodule