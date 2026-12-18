module IMM_EXT_RV32 (
    input  wire [31:0] i_Instruction,
    output reg  [31:0] o_Immediate
);

    wire [6:0] opcode = i_Instruction[6:0];
    wire [31:0] inst   = i_Instruction;

    always @(*) begin
        case (opcode)
            // Tipo I
            7'b0010011,
            7'b0000011,
            7'b1100111: o_Immediate = {{20{inst[31]}}, inst[31:20]};

            // Tipo S
            7'b0100011: o_Immediate = {{20{inst[31]}}, inst[31:25], inst[11:7]};

            // Tipo B
            7'b1100011: o_Immediate = {{19{inst[31]}}, inst[31], inst[7],
                                       inst[30:25], inst[11:8], 1'b0};

            // Tipo U
            7'b0110111,
            7'b0010111: o_Immediate = {inst[31:12], 12'b0};

            // Tipo J
            7'b1101111: o_Immediate = {{11{inst[31]}}, inst[31], inst[19:12],
                                       inst[20], inst[30:21], 1'b0};

            // Opcode não reconhecido
            default:    o_Immediate = 32'b0;
        endcase
    end

endmodule