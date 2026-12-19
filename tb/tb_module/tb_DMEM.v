`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: DMEM (SRAM 8 kB, escrita por byte, leitura síncrona)
module tb_DMEM;

    localparam N_WORDS = 2048;

    reg         r_Clk = 1'b0, r_Rst = 1'b1;
    reg  [31:0] r_Wdata = 0, r_Addr = 0;
    reg         r_We = 0, r_Oe = 0;
    reg  [3:0]  r_BW = 0;
    wire [31:0] w_Q;

    always #5 r_Clk = ~r_Clk;

    DMEM dut (.i_Clk(r_Clk), .i_Rst(r_Rst), .i_Data(r_Wdata), .i_Address(r_Addr),
              .i_Write_Enable(r_We), .i_oe(r_Oe), .i_Byte_Write(r_BW), .o_Data(w_Q));

    integer errors = 0, checks = 0, i;
    reg [31:0] r_Model [0:N_WORDS-1];
    reg [31:0] r_Exp, r_Hold;
    reg [10:0] r_W;

    task t_Check(input [31:0] got, input [31:0] exp, input [8*24-1:0] name);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: addr=%h -> %h (esperado %h)", name, r_Addr, got, exp);
            end
        end
    endtask

    task t_Write(input [31:0] a, input [31:0] d, input [3:0] bw);
        integer k;
        begin
            r_Addr = a; r_Wdata = d; r_BW = bw; r_We = 1'b1; r_Oe = 1'b0;
            @(posedge r_Clk); #1 r_We = 1'b0;
            for (k = 0; k < 4; k = k + 1)
                if (bw[k]) r_Model[a[12:2]][8*k +: 8] = d[8*k +: 8];
        end
    endtask

    task t_Read(input [31:0] a, input [8*24-1:0] name);
        begin
            r_Addr = a; r_Oe = 1'b1; @(posedge r_Clk); #1 r_Oe = 1'b0;
            t_Check(w_Q, r_Model[a[12:2]], name);
        end
    endtask

    initial begin
        $dumpfile("tb_DMEM.vcd");
        $dumpvars(0, tb_DMEM);

        @(posedge r_Clk); #1;
        t_Check(w_Q, 32'h0, "saida zerada no reset");
        r_Rst = 1'b0;

        // ---- Inicializa toda a memória com valores conhecidos ----
        for (i = 0; i < N_WORDS; i = i + 1) t_Write(32'h1001_0000 + 4 * i, 32'hA5A5_0000 + i, 4'b1111);
        t_Read(32'h1001_0000, "primeira palavra");
        t_Read(32'h1001_1FFC, "ultima palavra");

        // ---- Escrita por byte (cada pista) e por meia palavra ----
        t_Write(32'h1001_0040, 32'h1122_3344, 4'b1111);
        t_Write(32'h1001_0040, 32'h0000_00AA, 4'b0001); t_Read(32'h1001_0040, "byte 0");
        t_Write(32'h1001_0040, 32'h0000_BB00, 4'b0010); t_Read(32'h1001_0040, "byte 1");
        t_Write(32'h1001_0040, 32'h00CC_0000, 4'b0100); t_Read(32'h1001_0040, "byte 2");
        t_Write(32'h1001_0040, 32'hDD00_0000, 4'b1000); t_Read(32'h1001_0040, "byte 3");
        t_Check(w_Q, 32'hDDCC_BBAA, "4 bytes independentes");
        t_Write(32'h1001_0044, 32'h1234_5678, 4'b1111);
        t_Write(32'h1001_0044, 32'hFFFF_0000, 4'b1100); t_Read(32'h1001_0044, "meia palavra alta");
        t_Check(w_Q, 32'hFFFF_5678, "sh alto");
        t_Write(32'h1001_0044, 32'h0000_0000, 4'b0000); t_Read(32'h1001_0044, "bw=0 nao escreve");

        // ---- we=0 não escreve ----
        r_Addr = 32'h1001_0048; r_Wdata = 32'hFFFF_FFFF; r_BW = 4'b1111; r_We = 1'b0;
        @(posedge r_Clk); #1;
        t_Read(32'h1001_0048, "we=0 nao escreve");

        // ---- Leitura síncrona e oe=0 mantendo a saída ----
        t_Read(32'h1001_0040, "valor A");
        r_Hold = w_Q;
        r_Addr = 32'h1001_0044; r_Oe = 1'b0; @(posedge r_Clk); #1;
        t_Check(w_Q, r_Hold, "oe=0 mantem saida");
        r_Oe = 1'b1; #2;
        t_Check(w_Q, r_Hold, "so muda na borda");
        @(posedge r_Clk); #1 r_Oe = 1'b0;
        t_Check(w_Q, r_Model[32'h1001_0044 >> 2 & 11'h7FF], "depois da borda");

        // ---- Operações aleatórias contra o modelo ----
        for (i = 0; i < 20000; i = i + 1) begin
            r_W = $random;
            if ($random & 1) t_Write(32'h1001_0000 + {r_W, 2'b00}, $random, $random);
            else             t_Read (32'h1001_0000 + {r_W, 2'b00}, "aleatorio");
        end

        $display("tb_DMEM: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
