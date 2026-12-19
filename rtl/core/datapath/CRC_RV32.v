`include "rvbl2_defines.vh"

module CRC_RV32 (
    input  [31:0] i_A,       // rs1: dado (8, 16 ou 32 bits)
    input  [31:0] i_B,       // rs2: CRC inicial / acumulado [15:0]
    input  [3:0]  i_CRC_Sel,
    output reg [31:0] o_Result
);

    localparam [15:0] c_POLY = `c_CRC_POLY;

    // Resultados
    reg [15:0] r_Crc8;
    reg [15:0] r_Crc16;
    reg [15:0] r_Crc32;

    // Variáveis internas independentes
    reg [15:0] r_C8;
    reg [15:0] r_C16;
    reg [15:0] r_C32;

    reg r_Fb8;
    reg r_Fb16;
    reg r_Fb32;

    integer k8;
    integer k16;
    integer k32;

    // CRC de 8 bits
    always @(*) begin
        r_C8 = i_B[15:0];

        for (k8 = 7; k8 >= 0; k8 = k8 - 1) begin
            r_Fb8 = r_C8[15] ^ i_A[k8];
            r_C8 = {r_C8[14:0], 1'b0};

            if (r_Fb8)
                r_C8 = r_C8 ^ c_POLY;
        end

        r_Crc8 = r_C8;
    end

    // CRC de 16 bits
    always @(*) begin
        r_C16 = i_B[15:0];

        for (k16 = 15; k16 >= 0; k16 = k16 - 1) begin
            r_Fb16 = r_C16[15] ^ i_A[k16];
            r_C16 = {r_C16[14:0], 1'b0};

            if (r_Fb16)
                r_C16 = r_C16 ^ c_POLY;
        end

        r_Crc16 = r_C16;
    end

    // CRC de 32 bits
    always @(*) begin
        r_C32 = i_B[15:0];

        for (k32 = 31; k32 >= 0; k32 = k32 - 1) begin
            r_Fb32 = r_C32[15] ^ i_A[k32];
            r_C32 = {r_C32[14:0], 1'b0};

            if (r_Fb32)
                r_C32 = r_C32 ^ c_POLY;
        end

        r_Crc32 = r_C32;
    end

    // MUX de saída
    always @(*) begin
        case (i_CRC_Sel)
            4'h0: o_Result = {16'b0, r_Crc8};
            4'h1: o_Result = {16'b0, r_Crc16};
            4'h2: o_Result = {16'b0, r_Crc32};
            default: o_Result = 32'b0;
        endcase
    end

endmodule
