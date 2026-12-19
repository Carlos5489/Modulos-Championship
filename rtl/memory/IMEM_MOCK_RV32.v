/*
 * IMEM_MOCK
 * Memória de instruções reduzida (Mock Simples) para o ChipInventor.
 *
 * Programa de 3 instruções:
 *     0x0040_0000: addi x5, x0, 10     ->  x5 = 10
 *     0x0040_0004: addi x6, x0, 5      ->  x6 = 5
 *     0x0040_0008: add  x7, x5, x6     ->  x7 = 15   (resultado esperado)
 *     demais endereços: NOP (addi x0, x0, 0)
 *
 * Interface e temporização síncronas iguais às da IMEM.v.
 */
module IMEM_MOCK_RV32 (
    input             i_Clk,
    input             i_Rst,
    input      [31:0] i_Address,
    input             i_oe,
    output reg [31:0] o_Instruction
);

    localparam [31:0] c_IR_NOP = 32'h0000_0013;

    always @(posedge i_Clk) begin
        if (i_Rst) begin
            o_Instruction <= c_IR_NOP;
        end
        else if (i_oe) begin
            case (i_Address)
                32'h0040_0000: o_Instruction <= 32'h00A0_0293;   // addi x5, x0, 10
                32'h0040_0004: o_Instruction <= 32'h0050_0313;   // addi x6, x0, 5
                32'h0040_0008: o_Instruction <= 32'h0062_83B3;   // add  x7, x5, x6
                default:       o_Instruction <= c_IR_NOP;        // NOP
            endcase
        end
    end

endmodule
