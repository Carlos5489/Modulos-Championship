`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: IMM_EXT_RV32
// Um "montador" no testbench codifica imediatos aleatórios em cada formato
// (I, S, B, U, J); o módulo deve recuperar exatamente o valor estendido.
module tb_IMM_EXT_RV32;

    reg  [31:0] r_Instr;
    wire [31:0] w_Imm;

    IMM_EXT_RV32 dut (.i_Instruction(r_Instr), .o_Immediate(w_Imm));

    integer errors = 0, checks = 0, i;
    reg [31:0] r_Rnd, r_Exp;
    reg [4:0]  r_Rd, r_Rs1, r_Rs2;
    reg [2:0]  r_F3;

    // ---- Codificadores ----
    function [31:0] f_I(input [11:0] imm, input [4:0] rs1, input [2:0] f3, input [4:0] rd, input [6:0] op);
        f_I = {imm, rs1, f3, rd, op};
    endfunction
    function [31:0] f_S(input [11:0] imm, input [4:0] rs2, input [4:0] rs1, input [2:0] f3);
        f_S = {imm[11:5], rs2, rs1, f3, imm[4:0], `c_OP_STORE};
    endfunction
    function [31:0] f_B(input [12:0] imm, input [4:0] rs2, input [4:0] rs1, input [2:0] f3);
        f_B = {imm[12], imm[10:5], rs2, rs1, f3, imm[4:1], imm[11], `c_OP_BRANCH};
    endfunction
    function [31:0] f_U(input [19:0] imm, input [4:0] rd, input [6:0] op);
        f_U = {imm, rd, op};
    endfunction
    function [31:0] f_J(input [20:0] imm, input [4:0] rd);
        f_J = {imm[20], imm[10:1], imm[11], imm[19:12], rd, `c_OP_JAL};
    endfunction

    task t_Check(input [31:0] instr, input [31:0] exp, input [8*12-1:0] name);
        begin
            r_Instr = instr; #1;
            checks = checks + 1;
            if (w_Imm !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: instr=%h -> imm=%h (esperado %h)", name, instr, w_Imm, exp);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_IMM_EXT_RV32.vcd");
        $dumpvars(0, tb_IMM_EXT_RV32);

        // ---- Instruções reais do firmware de teste ----
        t_Check(32'hFFD2_8313, 32'hFFFF_FFFD, "addi -3");      // addi x6, x5, -3
        t_Check(32'hDEFE_8E93, 32'hFFFF_FDEF, "addi -529");    // addi x29, x29, -529
        t_Check(32'h0042_A383, 32'h0000_0004, "lw 4");         // lw x7, 4(x5)
        t_Check(32'h000F_8067, 32'h0000_0000, "jalr 0");       // jalr x0, 0(x31)
        t_Check(32'h3E62_9463, 32'h0000_03E8, "bne +0x3E8");   // bne x5, x6, +0x3E8
        t_Check(32'h1234_52B7, 32'h1234_5000, "lui");          // lui x5, 0x12345
        t_Check(32'h0000_1297, 32'h0000_1000, "auipc");        // auipc x5, 0x1
        t_Check(32'h1FC0_006F, 32'h0000_01FC, "jal +0x1FC");   // jal x0, +0x1FC
        t_Check(32'h0000_006F, 32'h0000_0000, "jal 0");        // jal x0, 0
        // ---- Opcodes sem imediato -> 0 ----
        t_Check(32'h0062_83B3, 32'h0, "tipo R");                // add
        t_Check(32'h8084_8433, 32'h0, "crcb");
        t_Check(32'h0000_0073, 32'h0, "ecall");
        t_Check(32'h0FF0_000F, 32'h0, "fence");

        // ---- Aleatórios por formato ----
        for (i = 0; i < 5000; i = i + 1) begin
            r_Rnd = $random; r_Rd = $random; r_Rs1 = $random; r_Rs2 = $random; r_F3 = $random;

            r_Exp = {{20{r_Rnd[11]}}, r_Rnd[11:0]};
            t_Check(f_I(r_Rnd[11:0], r_Rs1, r_F3, r_Rd, `c_OP_IMM),  r_Exp, "I OP_IMM");
            t_Check(f_I(r_Rnd[11:0], r_Rs1, r_F3, r_Rd, `c_OP_LOAD), r_Exp, "I LOAD");
            t_Check(f_I(r_Rnd[11:0], r_Rs1, 3'b000, r_Rd, `c_OP_JALR), r_Exp, "I JALR");
            t_Check(f_S(r_Rnd[11:0], r_Rs2, r_Rs1, r_F3), r_Exp, "S");

            r_Exp = {{19{r_Rnd[12]}}, r_Rnd[12:1], 1'b0};
            t_Check(f_B({r_Rnd[12:1], 1'b0}, r_Rs2, r_Rs1, r_F3), r_Exp, "B");

            r_Exp = {r_Rnd[31:12], 12'b0};
            t_Check(f_U(r_Rnd[31:12], r_Rd, `c_OP_LUI),   r_Exp, "U LUI");
            t_Check(f_U(r_Rnd[31:12], r_Rd, `c_OP_AUIPC), r_Exp, "U AUIPC");

            r_Exp = {{11{r_Rnd[20]}}, r_Rnd[20:1], 1'b0};
            t_Check(f_J({r_Rnd[20:1], 1'b0}, r_Rd), r_Exp, "J");
        end

        $display("tb_IMM_EXT_RV32: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
