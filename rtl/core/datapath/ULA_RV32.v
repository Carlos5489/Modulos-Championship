`include "rvbl2_defines.vh"

module ULA_RV32 (
    input  [31:0] i_A,
    input  [31:0] i_B,
    input  [`c_ALU_SEL_W-1:0] i_ALU_Sel,
    output reg [31:0] o_Q
);

    /* Blocos combinacionais: um para cada operação */
    wire [4:0]  w_Shamt = i_B[4:0];
    wire [31:0] w_Add   = i_A + i_B;
    wire [31:0] w_Sub   = i_A - i_B;
    wire [31:0] w_And   = i_A & i_B;
    wire [31:0] w_Or    = i_A | i_B;
    wire [31:0] w_Xor   = i_A ^ i_B;
    wire [31:0] w_Sll   = i_A << w_Shamt;
    wire [31:0] w_Srl   = i_A >> w_Shamt;
    wire [31:0] w_Sra   = $signed(i_A) >>> w_Shamt;
    wire [31:0] w_Slt   = {31'b0, ($signed(i_A) < $signed(i_B))};
    wire [31:0] w_Sltu  = {31'b0, (i_A < i_B)};

    /* Mux de saída */
    always @(*) begin
        case (i_ALU_Sel)
            `c_ALU_PASS_B: o_Q = i_B;
            `c_ALU_ADD:    o_Q = w_Add;
            `c_ALU_SUB:    o_Q = w_Sub;
            `c_ALU_AND:    o_Q = w_And;
            `c_ALU_OR:     o_Q = w_Or;
            `c_ALU_XOR:    o_Q = w_Xor;
            `c_ALU_SLL:    o_Q = w_Sll;
            `c_ALU_SRL:    o_Q = w_Srl;
            `c_ALU_SRA:    o_Q = w_Sra;
            `c_ALU_SLT:    o_Q = w_Slt;
            `c_ALU_SLTU:   o_Q = w_Sltu;
            default:  o_Q = 32'b0;
        endcase
    end
endmodule