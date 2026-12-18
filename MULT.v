`timescale 1ns / 1ps

module MULT (
    input  [31:0] i_A,          
    input  [31:0] i_B,          
    input  [3:0]  i_Mult_Sel,  
    output [31:0] o_Result
);
    
    // Instruções de multiplicação de acordo com o sinal de controle da UC
    localparam c_MUL    = 4'h0;
    localparam c_MULH   = 4'h1;
    localparam c_MULHSU = 4'h2;
    localparam c_MULHU  = 4'h3;

    // Controle dos três multiplexadores
    reg r_A_Signed;   // 1'b1 = A com sinal
    reg r_B_Signed;   // 1'b1 = B com sinal
    reg r_High;       // 1'b1 = metade superior do produto

    // Seleção das entradas conforme a instrução
    always @(*) begin
        case (i_Mult_Sel)
            c_MUL:    begin r_A_Signed = 1'b1; r_B_Signed = 1'b1; r_High = 1'b0; end
            c_MULH:   begin r_A_Signed = 1'b1; r_B_Signed = 1'b1; r_High = 1'b1; end
            c_MULHSU: begin r_A_Signed = 1'b1; r_B_Signed = 1'b0; r_High = 1'b1; end
            c_MULHU:  begin r_A_Signed = 1'b0; r_B_Signed = 1'b0; r_High = 1'b1; end
            default:  begin r_A_Signed = 1'b1; r_B_Signed = 1'b1; r_High = 1'b0; end
        endcase
    end

    // Mux de A e de B: extensão com sinal ou com zeros (33 bits)
    wire signed [32:0] w_A_Ext = {r_A_Signed & i_A[31], i_A};
    wire signed [32:0] w_B_Ext = {r_B_Signed & i_B[31], i_B};

    // Multiplicação combinacional (os 64 bits baixos são o produto de 64 bits)
    wire signed [65:0] w_Product = w_A_Ext * w_B_Ext;

    // Mux de resultado: metade inferior ou superior
    assign o_Result = r_High ? w_Product[63:32] : w_Product[31:0];

endmodule
