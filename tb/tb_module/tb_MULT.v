`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: MULT (Zmmul, Tabela 10)
module tb_MULT;

    reg  [31:0] r_A, r_B;
    reg  [3:0]  r_Sel;
    wire [31:0] w_Result;

    MULT dut (.i_A(r_A), .i_B(r_B), .i_Mult_Sel(r_Sel), .o_Result(w_Result));

    integer errors = 0, checks = 0, i, op;

    function [31:0] f_Model(input [3:0] s, input [31:0] a, input [31:0] b);
        reg [63:0] ea, eb, p;
        begin
            case (s)
                `c_MULT_MULHU:  begin ea = {32'b0, a};         eb = {32'b0, b};         end
                `c_MULT_MULHSU: begin ea = {{32{a[31]}}, a};   eb = {32'b0, b};         end
                default:        begin ea = {{32{a[31]}}, a};   eb = {{32{b[31]}}, b};   end
            endcase
            p = ea * eb;                                   // mod 2^64
            f_Model = (s == `c_MULT_MUL) ? p[31:0] : p[63:32];
        end
    endfunction

    task t_Check(input [3:0] s, input [31:0] a, input [31:0] b, input [31:0] exp);
        begin
            r_Sel = s; r_A = a; r_B = b; #1;
            checks = checks + 1;
            if (w_Result !== exp) begin
                errors = errors + 1;
                $display("ERRO sel=%h A=%h B=%h -> %h (esperado %h)", s, a, b, w_Result, exp);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_MULT.vcd");
        $dumpvars(0, tb_MULT);

        // ---- Casos do firmware de teste ----
        t_Check(`c_MULT_MUL,    32'd100000,     32'd2,          32'd200000);      // 0x30D40
        t_Check(`c_MULT_MUL,    32'hEE6B_2800,  32'd2,          32'hDCD6_5000);
        t_Check(`c_MULT_MULH,   32'd100000,     32'd2,          32'd0);
        t_Check(`c_MULT_MULH,   32'hEE6B_2800,  32'd2,          32'hFFFF_FFFF);
        t_Check(`c_MULT_MULHU,  32'hEE6B_2800,  32'd2,          32'd1);
        t_Check(`c_MULT_MULHSU, 32'hEE6B_2800,  32'd2,          32'hFFFF_FFFF);
        t_Check(`c_MULT_MULHSU, 32'd2,          32'hEE6B_2800,  32'd1);
        // ---- Casos-limite ----
        t_Check(`c_MULT_MUL,    32'hFFFF_FFFD,  32'd4,          32'hFFFF_FFF4);   // -3*4 = -12
        t_Check(`c_MULT_MULH,   32'h8000_0000,  32'h8000_0000,  32'h4000_0000);   // (-2^31)^2
        t_Check(`c_MULT_MULHU,  32'hFFFF_FFFF,  32'hFFFF_FFFF,  32'hFFFF_FFFE);
        t_Check(`c_MULT_MULHSU, 32'hFFFF_FFFF,  32'hFFFF_FFFF,  32'hFFFF_FFFF);   // -1 * (2^32-1)
        t_Check(`c_MULT_MULH,   32'hFFFF_FFFF,  32'hFFFF_FFFF,  32'h0000_0000);   // -1 * -1 = 1
        t_Check(`c_MULT_MUL,    32'h0000_0000,  32'hFFFF_FFFF,  32'h0000_0000);

        // ---- Vetores aleatórios ----
        for (op = 0; op <= 3; op = op + 1)
            for (i = 0; i < 20000; i = i + 1) begin
                r_A = $random; r_B = $random;
                t_Check(op[3:0], r_A, r_B, f_Model(op[3:0], r_A, r_B));
            end

        $display("tb_MULT: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
