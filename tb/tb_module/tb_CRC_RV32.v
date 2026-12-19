`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: CRC_RV32 (Xicrc, Tabela 11)
// rs1 (i_A) = dado, rs2 (i_B) = CRC acumulado. Polinômio 0x1021, MSB primeiro.
module tb_CRC_RV32;

    reg  [31:0] r_A, r_B;
    reg  [3:0]  r_Sel;
    wire [31:0] w_Result;

    CRC_RV32 dut (.i_A(r_A), .i_B(r_B), .i_CRC_Sel(r_Sel), .o_Result(w_Result));

    integer errors = 0, checks = 0, i;
    reg [15:0] r_Crc;
    reg [31:0] r_Word;

    // Modelo de referência: processa n bits de 'd' (MSB primeiro) sobre 'c'
    function [15:0] f_Crc(input [15:0] c, input [31:0] d, input integer n);
        integer k;
        reg fb;
        begin
            f_Crc = c;
            for (k = n - 1; k >= 0; k = k - 1) begin
                fb    = f_Crc[15] ^ d[k];
                f_Crc = {f_Crc[14:0], 1'b0} ^ (fb ? 16'h1021 : 16'h0000);
            end
        end
    endfunction

    task t_Run(input [3:0] s, input [31:0] data, input [15:0] crc);
        begin
            r_Sel = s; r_A = data; r_B = {16'hA5A5, crc}; #1;    // bits altos de rs2 são ignorados
        end
    endtask

    task t_Expect(input [31:0] exp, input [8*24-1:0] name);
        begin
            checks = checks + 1;
            if (w_Result !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: sel=%h A=%h B=%h -> %h (esperado %h)", name, r_Sel, r_A, r_B, w_Result, exp);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_CRC_RV32.vcd");
        $dumpvars(0, tb_CRC_RV32);

        // ---- Vetor padrão CRC-16/CCITT-FALSE: "123456789" -> 0x29B1 ----
        r_Crc = 16'hFFFF;
        for (i = 0; i < 9; i = i + 1) begin
            t_Run(`c_CRC_CRCB, 32'hFFFF_FF00 | (8'h31 + i), r_Crc);   // bits [31:8] devem ser ignorados
            r_Crc = w_Result[15:0];
        end
        t_Expect({16'h0, 16'h29B1}, "CCITT 123456789");

        // ---- Vetores do firmware de teste (todos devem dar 0x1E82) ----
        r_Crc = 16'hFFFF;
        for (i = 0; i < 8; i = i + 1) begin
            t_Run(`c_CRC_CRCB, {24'h0, (i == 0) ? 8'h12 : (i == 1) ? 8'h34 : (i == 2) ? 8'h56 :
                                      (i == 3) ? 8'h78 : (i == 4) ? 8'h90 : (i == 5) ? 8'hAB :
                                      (i == 6) ? 8'hCD : 8'hEF}, r_Crc);
            r_Crc = w_Result[15:0];
        end
        t_Expect(32'h0000_1E82, "firmware CRCB");

        t_Run(`c_CRC_CRCH, 32'h0000_1234, 16'hFFFF); r_Crc = w_Result[15:0];
        t_Run(`c_CRC_CRCH, 32'h0000_5678, r_Crc);    r_Crc = w_Result[15:0];
        t_Run(`c_CRC_CRCH, 32'h0000_90AB, r_Crc);    r_Crc = w_Result[15:0];
        t_Run(`c_CRC_CRCH, 32'hFFFF_CDEF, r_Crc);    // bits [31:16] ignorados
        t_Expect(32'h0000_1E82, "firmware CRCH");

        t_Run(`c_CRC_CRCW, 32'h1234_5678, 16'hFFFF); r_Crc = w_Result[15:0];
        t_Run(`c_CRC_CRCW, 32'h90AB_CDEF, r_Crc);
        t_Expect(32'h0000_1E82, "firmware CRCW");

        // ---- Seleção inválida -> 0 ----
        t_Run(4'h3, 32'h1234_5678, 16'hFFFF); t_Expect(32'h0, "sel invalido 3");
        t_Run(4'hF, 32'h1234_5678, 16'hFFFF); t_Expect(32'h0, "sel invalido F");

        // ---- Aleatórios: modelo + consistência CRCW == 4 x CRCB ----
        for (i = 0; i < 20000; i = i + 1) begin
            r_Word = $random; r_Crc = $random;
            t_Run(`c_CRC_CRCB, r_Word, r_Crc); t_Expect({16'h0, f_Crc(r_Crc, r_Word, 8)},  "aleatorio CRCB");
            t_Run(`c_CRC_CRCH, r_Word, r_Crc); t_Expect({16'h0, f_Crc(r_Crc, r_Word, 16)}, "aleatorio CRCH");
            t_Run(`c_CRC_CRCW, r_Word, r_Crc); t_Expect({16'h0, f_Crc(r_Crc, r_Word, 32)}, "aleatorio CRCW");
            t_Expect({16'h0, f_Crc(f_Crc(f_Crc(f_Crc(r_Crc, r_Word[31:24], 8), r_Word[23:16], 8),
                                          r_Word[15:8], 8), r_Word[7:0], 8)}, "CRCW = 4 bytes");
        end

        $display("tb_CRC_RV32: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
