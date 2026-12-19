/*
 * IMEM_MOCK
 * Memória de instruções reduzida para o fluxo do OpenLane
 * (README do firmware CCX_Brasil_Edition_Firmware_Stage_2, "Mock Simples").
 *
 * O firmware completo (IMEM.v) vira um grande bloco de lógica combinacional na
 * síntese e gera células desnecessárias. Para a implementação física usa-se
 * este programa de 3 instruções:
 *
 *     0x0040_0000: addi x5, x0, 10     ->  x5 = 10
 *     0x0040_0004: addi x6, x0, 5      ->  x6 = 5
 *     0x0040_0008: add  x7, x5, x6     ->  x7 = 15   (resultado esperado)
 *     demais endereços: NOP (addi x0, x0, 0)
 *
 * IMPORTANTE: a interface e a temporização são IGUAIS às da IMEM.v
 * (leitura síncrona com oe), porque a Unidade de Controle conta com a
 * instrução chegando em data_o no estado DECODE. O mock do README é
 * combinacional; aqui ele foi adaptado para não alterar o núcleo.
 *
 * Seleção: o RVBL_TOP usa este módulo quando a macro RVBL2_IMEM_MOCK está
 * definida (no OpenLane: "VERILOG_DEFINES": ["RVBL2_IMEM_MOCK"]).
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
