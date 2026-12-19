`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: ADDR_DECODER (MMIO: faixas da IMEM e da DMEM, roteamento e seleção registrada)
module tb_ADDR_DECODER;

    reg         r_Clk = 1'b0, r_Rst = 1'b1;
    reg  [31:0] r_Addr;
    reg         r_We, r_Oe;
    reg  [3:0]  r_BW;
    wire [31:0] w_Addr;
    wire        w_DMEM_we, w_DMEM_oe, w_IMEM_oe, w_Sel;
    wire [3:0]  w_BW;

    always #5 r_Clk = ~r_Clk;

    ADDR_DECODER dut (
        .i_Clk(r_Clk), .i_Rst(r_Rst), .i_Address(r_Addr), .i_Write_Enable(r_We), .i_oe(r_Oe),
        .i_Byte_Write(r_BW), .o_Address(w_Addr), .o_DMEM_we(w_DMEM_we), .o_DMEM_oe(w_DMEM_oe),
        .o_IMEM_oe(w_IMEM_oe), .o_Byte_Write(w_BW), .o_Mux_Sel(w_Sel)
    );

    integer errors = 0, checks = 0, i;
    reg r_Is_IMEM, r_Is_DMEM, r_Prev_DMEM;

    task t_Check(input [31:0] got, input [31:0] exp, input [8*20-1:0] name);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: addr=%h -> %h (esperado %h)", name, r_Addr, got, exp);
            end
        end
    endtask

    // Aplica um endereço e confere as saídas combinacionais
    task t_Addr(input [31:0] a, input is_imem, input is_dmem);
        begin
            r_Addr = a; r_We = 1'b1; r_Oe = 1'b1; r_BW = 4'b1010; #1;
            t_Check(w_Addr,     {a[31:2], 2'b00},           "endereco alinhado");
            t_Check(w_IMEM_oe,  is_imem,                    "IMEM oe");
            t_Check(w_DMEM_oe,  is_dmem,                    "DMEM oe");
            t_Check(w_DMEM_we,  is_dmem,                    "DMEM we");
            t_Check(w_BW,       is_dmem ? 4'b1010 : 4'b0,  "byte write");
            r_We = 1'b0; r_Oe = 1'b0; #1;
            t_Check(w_IMEM_oe | w_DMEM_oe | w_DMEM_we, 1'b0, "sem oe/we");
        end
    endtask

    initial begin
        $dumpfile("tb_ADDR_DECODER.vcd");
        $dumpvars(0, tb_ADDR_DECODER);
        r_Addr = 0; r_We = 0; r_Oe = 0; r_BW = 0;

        repeat (2) @(posedge r_Clk); #1;
        t_Check(w_Sel, `c_DATA_SEL_IMEM, "sel no reset");
        r_Rst = 1'b0;

        // ---- Limites das faixas ----
        t_Addr(32'h0040_0000, 1, 0);   // início da IMEM
        t_Addr(32'h007F_FFFC, 1, 0);   // fim da IMEM
        t_Addr(32'h003F_FFFC, 0, 0);   // logo antes da IMEM
        t_Addr(32'h0080_0000, 0, 0);   // logo depois da IMEM
        t_Addr(32'h1001_0000, 0, 1);   // início da DMEM
        t_Addr(32'h1001_1FFC, 0, 1);   // fim da DMEM
        t_Addr(32'h1000_FFFC, 0, 0);   // logo antes da DMEM
        t_Addr(32'h1001_2000, 0, 0);   // logo depois da DMEM
        t_Addr(32'h0000_0000, 0, 0);
        t_Addr(32'hFFFF_FFFC, 0, 0);
        t_Addr(32'h1001_0003, 0, 1);   // bits [1:0] são descartados

        // ---- Seleção do mux registrada: acompanha o endereço do ciclo anterior ----
        r_Addr = 32'h1001_0010; @(posedge r_Clk); #1;
        t_Check(w_Sel, `c_DATA_SEL_DMEM, "sel apos DMEM");
        r_Addr = 32'h0040_0010; #1;
        t_Check(w_Sel, `c_DATA_SEL_DMEM, "sel so muda na borda");
        @(posedge r_Clk); #1;
        t_Check(w_Sel, `c_DATA_SEL_IMEM, "sel apos IMEM");

        // ---- Aleatórios ----
        r_Prev_DMEM = 1'b0;
        for (i = 0; i < 20000; i = i + 1) begin
            case (i % 3)
                0: r_Addr = 32'h0040_0000 | ($random & 32'h003F_FFFF);
                1: r_Addr = 32'h1001_0000 | ($random & 32'h0000_1FFF);
                2: r_Addr = $random;
            endcase
            r_Is_IMEM = (r_Addr >= 32'h0040_0000) && (r_Addr <= 32'h007F_FFFF);
            r_Is_DMEM = (r_Addr >= 32'h1001_0000) && (r_Addr <= 32'h1001_1FFF);
            r_We = $random; r_Oe = $random; r_BW = $random; #1;
            t_Check(w_IMEM_oe, r_Oe & r_Is_IMEM,          "aleat IMEM oe");
            t_Check(w_DMEM_oe, r_Oe & r_Is_DMEM,          "aleat DMEM oe");
            t_Check(w_DMEM_we, r_We & r_Is_DMEM,          "aleat DMEM we");
            t_Check(w_BW,      r_Is_DMEM ? r_BW : 4'b0,   "aleat bw");
            t_Check(w_Sel,     r_Prev_DMEM,               "aleat sel");
            @(posedge r_Clk); #1;
            r_Prev_DMEM = r_Is_DMEM;
        end

        // ---- Reset zera a seleção ----
        r_Addr = 32'h1001_0000; @(posedge r_Clk); #1;
        r_Rst = 1'b1; @(posedge r_Clk); #1;
        t_Check(w_Sel, `c_DATA_SEL_IMEM, "sel apos reset");

        $display("tb_ADDR_DECODER: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
