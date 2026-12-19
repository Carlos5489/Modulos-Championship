module BRANCH_CMP_RV32 (
    input  wire [31:0] i_A,
    input  wire [31:0] i_B,
    input  wire [2:0]  i_Funct3,
    output reg         o_Taken
);

    always @(*) begin
        case (i_Funct3)
            3'b000: o_Taken = (i_A == i_B);                      // BEQ
            3'b001: o_Taken = (i_A != i_B);                      // BNE
            3'b100: o_Taken = ($signed(i_A) < $signed(i_B));     // BLT
            3'b101: o_Taken = ($signed(i_A) >= $signed(i_B));    // BGE
            3'b110: o_Taken = (i_A < i_B);                       // BLTU
            3'b111: o_Taken = (i_A >= i_B);                      // BGEU
            default: o_Taken = 1'b0;                             // Não reconhecido
        endcase
    end

endmodule