`timescale 1ns/1ps

// Testbench unitário: ULA_RV32 (Tabela 9 do Block Guide)
module testbench();

    localparam [3:0] c_ALU_PASS_B = 4'h0;
    localparam [3:0] c_ALU_ADD    = 4'h1;
    localparam [3:0] c_ALU_SUB    = 4'h2;
    localparam [3:0] c_ALU_AND    = 4'h3;
    localparam [3:0] c_ALU_OR     = 4'h4;
    localparam [3:0] c_ALU_XOR    = 4'h5;
    localparam [3:0] c_ALU_SLL    = 4'h6;
    localparam [3:0] c_ALU_SRL    = 4'h7;
    localparam [3:0] c_ALU_SRA    = 4'h8;
    localparam [3:0] c_ALU_SLT    = 4'h9;
    localparam [3:0] c_ALU_SLTU   = 4'hA;

    reg  [31:0] r_A, r_B;
    reg  [3:0]  r_Sel;
    wire [31:0] w_Q;

    top dut (.i_A(r_A), .i_B(r_B), .i_ALU_Sel(r_Sel), .o_Q(w_Q));

    integer errors = 0, checks = 0, i, op;

    function [31:0] f_Model(input [3:0] s, input [31:0] a, input [31:0] b);
        reg signed [31:0] sa, sb;
        begin
            sa = a; sb = b;
            case (s)
                c_ALU_PASS_B: f_Model = b;
                c_ALU_ADD:    f_Model = a + b;
                c_ALU_SUB:    f_Model = a - b;
                c_ALU_AND:    f_Model = a & b;
                c_ALU_OR:     f_Model = a | b;
                c_ALU_XOR:    f_Model = a ^ b;
                c_ALU_SLL:    f_Model = a << b[4:0];
                c_ALU_SRL:    f_Model = a >> b[4:0];
                c_ALU_SRA:    f_Model = sa >>> b[4:0];
                c_ALU_SLT:    f_Model = (sa < sb) ? 32'd1 : 32'd0;
                c_ALU_SLTU:   f_Model = (a < b)   ? 32'd1 : 32'd0;
                default:      f_Model = 32'd0;
            endcase
        end
    endfunction

    task t_Check(input [3:0] s, input [31:0] a, input [31:0] b, input [31:0] exp);
        begin
            r_Sel = s; r_A = a; r_B = b; #1;
            checks = checks + 1;
            if (w_Q !== exp) begin
                errors = errors + 1;
                $display("ERRO sel=%h A=%h B=%h -> Q=%h (esperado %h)", s, a, b, w_Q, exp);
            end
        end
    endtask

    initial begin
        $dumpfile("testbench.vcd");
        $dumpvars(0, testbench);

        t_Check(c_ALU_PASS_B, 32'hDEAD_BEEF, 32'h1234_5000, 32'h1234_5000);
        t_Check(c_ALU_ADD,    32'h7FFF_FFFF, 32'h0000_0001, 32'h8000_0000);
        t_Check(c_ALU_ADD,    32'hFFFF_FFFF, 32'h0000_0001, 32'h0000_0000);
        t_Check(c_ALU_SUB,    32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF);
        t_Check(c_ALU_SUB,    32'h8000_0000, 32'h0000_0001, 32'h7FFF_FFFF);
        t_Check(c_ALU_AND,    32'hF0F0_F0F0, 32'hFF00_FF00, 32'hF000_F000);
        t_Check(c_ALU_OR,     32'hF0F0_F0F0, 32'h0F0F_0F0F, 32'hFFFF_FFFF);
        t_Check(c_ALU_XOR,    32'hAAAA_AAAA, 32'hFFFF_FFFF, 32'h5555_5555);
        t_Check(c_ALU_SLL,    32'h0000_0001, 32'd31,        32'h8000_0000);
        t_Check(c_ALU_SLL,    32'h1234_5678, 32'd0,         32'h1234_5678);
        t_Check(c_ALU_SLL,    32'h0000_0001, 32'h0000_0021, 32'h0000_0002);
        t_Check(c_ALU_SRL,    32'h8000_0000, 32'd31,        32'h0000_0001);
        t_Check(c_ALU_SRA,    32'h8000_0000, 32'd31,        32'hFFFF_FFFF);
        t_Check(c_ALU_SRA,    32'h7FFF_FFFF, 32'd4,         32'h07FF_FFFF);
        t_Check(c_ALU_SRA,    32'hF000_0000, 32'h0000_0404, 32'hFF00_0000);
        t_Check(c_ALU_SLT,    32'hFFFF_FFFF, 32'h0000_0001, 32'd1);
        t_Check(c_ALU_SLTU,   32'hFFFF_FFFF, 32'h0000_0001, 32'd0);
        t_Check(c_ALU_SLT,    32'h8000_0000, 32'h7FFF_FFFF, 32'd1);
        t_Check(c_ALU_SLTU,   32'h8000_0000, 32'h7FFF_FFFF, 32'd0);
        t_Check(c_ALU_SLT,    32'h0000_0005, 32'h0000_0005, 32'd0);
        t_Check(4'hB,         32'h1234_5678, 32'h1111_1111, 32'd0);
        t_Check(4'hF,         32'h1234_5678, 32'h1111_1111, 32'd0);

        for (op = 0; op <= 10; op = op + 1)
            for (i = 0; i < 20000; i = i + 1) begin
                r_A = $random; r_B = $random;
                t_Check(op[3:0], r_A, r_B, f_Model(op[3:0], r_A, r_B));
            end

        $display("tb_ULA_RV32: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule