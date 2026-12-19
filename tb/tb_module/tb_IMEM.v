`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: IMEM (ROM com o firmware de teste, leitura síncrona)
module tb_IMEM;

    reg         r_Clk = 1'b0, r_Rst = 1'b1, r_Oe = 1'b0;
    reg  [31:0] r_Addr = 32'h0;
    wire [31:0] w_Data;

    always #5 r_Clk = ~r_Clk;

    IMEM dut (.i_Clk(r_Clk), .i_Rst(r_Rst), .i_Address(r_Addr), .i_oe(r_Oe), .o_Instruction(w_Data));

    integer errors = 0, checks = 0, i, n_valid;
    reg [31:0] r_Prev;

    task t_Check(input [31:0] got, input [31:0] exp, input [8*24-1:0] name);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: addr=%h -> %h (esperado %h)", name, r_Addr, got, exp);
            end
        end
    endtask

    // Leitura: apresenta o endereço com oe = 1 e espera uma borda
    task t_Read(input [31:0] a, input [31:0] exp, input [8*24-1:0] name);
        begin
            r_Addr = a; r_Oe = 1'b1; @(posedge r_Clk); #1;
            t_Check(w_Data, exp, name);
        end
    endtask

    initial begin
        $dumpfile("tb_IMEM.vcd");
        $dumpvars(0, tb_IMEM);

        // ---- Reset: saída = NOP ----
        @(posedge r_Clk); #1;
        t_Check(w_Data, `c_IR_NOP, "NOP no reset");
        r_Rst = 1'b0;

        // ---- Palavras conhecidas do firmware de teste ----
        t_Read(32'h0040_0000, 32'h1234_52B7, "lui x5 (1a instrucao)");
        t_Read(32'h0040_0004, 32'h1234_5337, "lui x6");
        t_Read(32'h0040_02C8, 32'h8084_8433, "crcb");
        t_Read(32'h0040_0260, 32'h02C5_8533, "mul");
        t_Read(32'h0040_03EC, 32'h0000_006F, "jal x0,0 (PASS)");
        t_Read(32'h0040_03F4, 32'h0000_006F, "jal x0,0 (FAIL)");
        t_Read(32'h0040_03F8, 32'h1234_5678, ".word constante");
        t_Read(32'h0040_0408, 32'h3333_3333, "ultima .word");

        // ---- Fora do programa / fora da IMEM -> NOP ----
        t_Read(32'h0040_040C, `c_IR_NOP, "apos o programa");
        t_Read(32'h0000_0000, `c_IR_NOP, "endereco 0");

        // ---- Leitura síncrona: a saída só muda na borda ----
        t_Read(32'h0040_0000, 32'h1234_52B7, "sincrona: valor 1");
        r_Addr = 32'h0040_0004; #2;
        t_Check(w_Data, 32'h1234_52B7, "antes da borda");
        @(posedge r_Clk); #1;
        t_Check(w_Data, 32'h1234_5337, "depois da borda");

        // ---- oe = 0 mantém a saída ----
        r_Oe = 1'b0; r_Addr = 32'h0040_02C8; @(posedge r_Clk); #1;
        t_Check(w_Data, 32'h1234_5337, "oe=0 mantem");

        // ---- Varredura: nenhuma palavra do programa é X/Z ----
        n_valid = 0;
        for (i = 0; i < 262; i = i + 1) begin
            r_Addr = 32'h0040_0000 + 4 * i; r_Oe = 1'b1; @(posedge r_Clk); #1;
            checks = checks + 1;
            if (^w_Data === 1'bx) begin errors = errors + 1; $display("ERRO X em %h", r_Addr); end
            if (w_Data !== `c_IR_NOP) n_valid = n_valid + 1;
        end
        $display("tb_IMEM: %0d palavras diferentes de NOP no firmware", n_valid);

        // ---- Reset no meio ----
        r_Rst = 1'b1; @(posedge r_Clk); #1;
        t_Check(w_Data, `c_IR_NOP, "NOP apos reset");

        $display("tb_IMEM: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
