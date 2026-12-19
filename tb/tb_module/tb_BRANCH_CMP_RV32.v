`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: BRANCH_CMP_RV32
module tb_BRANCH_CMP_RV32;

    reg  [31:0] r_A, r_B;
    reg  [2:0]  r_F3;
    wire        w_Taken;

    BRANCH_CMP_RV32 dut (.i_A(r_A), .i_B(r_B), .i_Funct3(r_F3), .o_Taken(w_Taken));

    integer errors = 0, checks = 0, i, f;

    function f_Model(input [2:0] f3, input [31:0] a, input [31:0] b);
        reg signed [31:0] sa, sb;
        begin
            sa = a; sb = b;
            case (f3)
                `c_F3_BEQ:  f_Model = (a == b);
                `c_F3_BNE:  f_Model = (a != b);
                `c_F3_BLT:  f_Model = (sa <  sb);
                `c_F3_BGE:  f_Model = (sa >= sb);
                `c_F3_BLTU: f_Model = (a <  b);
                `c_F3_BGEU: f_Model = (a >= b);
                default:    f_Model = 1'b0;            // 010 e 011 não existem
            endcase
        end
    endfunction

    task t_Check(input [2:0] f3, input [31:0] a, input [31:0] b, input exp);
        begin
            r_F3 = f3; r_A = a; r_B = b; #1;
            checks = checks + 1;
            if (w_Taken !== exp) begin
                errors = errors + 1;
                $display("ERRO f3=%b A=%h B=%h -> %b (esperado %b)", f3, a, b, w_Taken, exp);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_BRANCH_CMP_RV32.vcd");
        $dumpvars(0, tb_BRANCH_CMP_RV32);

        // ---- Dirigidos: sinal x sem sinal ----
        t_Check(`c_F3_BEQ,  32'd5,          32'd5,          1'b1);
        t_Check(`c_F3_BEQ,  32'd5,          32'd6,          1'b0);
        t_Check(`c_F3_BNE,  32'd5,          32'd6,          1'b1);
        t_Check(`c_F3_BNE,  32'd0,          32'd0,          1'b0);
        t_Check(`c_F3_BLT,  32'hFFFF_FFFF,  32'd1,          1'b1);   // -1 < 1
        t_Check(`c_F3_BLTU, 32'hFFFF_FFFF,  32'd1,          1'b0);   // 2^32-1 > 1
        t_Check(`c_F3_BGE,  32'd1,          32'hFFFF_FFFF,  1'b1);   // 1 >= -1
        t_Check(`c_F3_BGEU, 32'd1,          32'hFFFF_FFFF,  1'b0);
        t_Check(`c_F3_BGE,  32'h8000_0000,  32'h8000_0000,  1'b1);   // iguais
        t_Check(`c_F3_BLT,  32'h8000_0000,  32'h7FFF_FFFF,  1'b1);   // mínimo < máximo
        t_Check(`c_F3_BGEU, 32'h8000_0000,  32'h7FFF_FFFF,  1'b1);
        t_Check(3'b010,     32'd1,          32'd1,          1'b0);   // inválido
        t_Check(3'b011,     32'd1,          32'd2,          1'b0);   // inválido

        // ---- Aleatórios (inclui valores iguais) ----
        for (f = 0; f < 8; f = f + 1)
            for (i = 0; i < 10000; i = i + 1) begin
                r_A = $random; r_B = (i % 8 == 0) ? r_A : $random;
                t_Check(f[2:0], r_A, r_B, f_Model(f[2:0], r_A, r_B));
            end

        $display("tb_BRANCH_CMP_RV32: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
