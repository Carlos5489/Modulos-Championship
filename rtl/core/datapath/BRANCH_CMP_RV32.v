module BRANCH_CMP_RV32 (
    input  wire [31:0] i_A,
    input  wire [31:0] i_B,
    input  wire [2:0]  i_Funct3,
    output reg         o_Taken
);

    localparam [2:0] c_F3_BEQ  = 3'b000;
    localparam [2:0] c_F3_BNE  = 3'b001;
    localparam [2:0] c_F3_BLT  = 3'b100;
    localparam [2:0] c_F3_BGE  = 3'b101;
    localparam [2:0] c_F3_BLTU = 3'b110;
    localparam [2:0] c_F3_BGEU = 3'b111;

    always @(*) begin
        case (i_Funct3)
            c_F3_BEQ : o_Taken = (i_A == i_B);                      // BEQ
            c_F3_BNE : o_Taken = (i_A != i_B);                      // BNE
            c_F3_BLT : o_Taken = ($signed(i_A) < $signed(i_B));     // BLT
            c_F3_BGE : o_Taken = ($signed(i_A) >= $signed(i_B));    // BGE
            c_F3_BLTU: o_Taken = (i_A < i_B);                       // BLTU
            c_F3_BGEU: o_Taken = (i_A >= i_B);                      // BGEU
            default:   o_Taken = 1'b0;                              // Não reconhecido
        endcase
    end

endmodule