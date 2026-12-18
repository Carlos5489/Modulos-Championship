module ULA_RV32 (
    input  [31:0] i_A,
    input  [31:0] i_B,
    input  [3:0]  i_ALU_Sel,
    output reg [31:0] o_Q
);
    /* Códigos de seleção (Tabela 9 do guia) */
    localparam c_PASS_B = 4'h0;
    localparam c_ADD    = 4'h1;
    localparam c_SUB    = 4'h2;
    localparam c_AND    = 4'h3;
    localparam c_OR     = 4'h4;
    localparam c_XOR    = 4'h5;
    localparam c_SLL    = 4'h6;
    localparam c_SRL    = 4'h7;
    localparam c_SRA    = 4'h8;
    localparam c_SLT    = 4'h9;
    localparam c_SLTU   = 4'hA;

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
            c_PASS_B: o_Q = i_B;
            c_ADD:    o_Q = w_Add;
            c_SUB:    o_Q = w_Sub;
            c_AND:    o_Q = w_And;
            c_OR:     o_Q = w_Or;
            c_XOR:    o_Q = w_Xor;
            c_SLL:    o_Q = w_Sll;
            c_SRL:    o_Q = w_Srl;
            c_SRA:    o_Q = w_Sra;
            c_SLT:    o_Q = w_Slt;
            c_SLTU:   o_Q = w_Sltu;
            default:  o_Q = 32'b0;
        endcase
    end
endmodule