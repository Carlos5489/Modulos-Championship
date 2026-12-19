`timescale 1ns/1ps
`include "rvbl2_defines.vh"

/*
 * tb_RVBL_TOP_mock - testa o RVBL_TOP com a IMEM reduzida do OpenLane
 * Compilar com -DRVBL2_IMEM_MOCK (o script run_integration.sh faz isso com +MOCK).
 * Programa: x5 = 10; x6 = 5; x7 = x5 + x6  ->  esperado x7 = 15
 */
module tb_RVBL_TOP_mock;

    reg        clk_i = 1'b0, rst_i = 1'b1, rx_i = 1'b1;
    wire       tx_o;
    wire [7:0] pins_io;

    always #10 clk_i = ~clk_i;

    RVBL_TOP dut (.clk_i(clk_i), .rst_i(rst_i), .rx_i(rx_i), .tx_o(tx_o), .pins_io(pins_io));

    function [31:0] f_Reg(input [4:0] n);
        f_Reg = (n == 0) ? 32'h0 : dut.u_Core.u_Register_Unit.r_Registers[n];
    endfunction

    integer errors = 0;
    task t_Check(input [31:0] got, input [31:0] exp, input [8*16-1:0] name);
        begin
            if (got !== exp) begin errors = errors + 1; $display("  [ERRO] %0s = %h (esperado %h)", name, got, exp); end
            else                                          $display("  [ok]   %0s = %h", name, got);
        end
    endtask

    initial begin
        $dumpfile("tb_RVBL_TOP_mock.vcd");
        $dumpvars(0, tb_RVBL_TOP_mock);

`ifndef RVBL2_IMEM_MOCK
        $display("AVISO: compile com -DRVBL2_IMEM_MOCK para usar a IMEM_MOCK");
`endif
        repeat (3) @(posedge clk_i); #1 rst_i = 1'b0;

        repeat (12) @(posedge clk_i); #1;   // 3 instruções x 4 ciclos
        $display("tb_RVBL_TOP_mock: apos 3 instrucoes (PC = %h)", dut.u_Core.w_PC);
        t_Check(f_Reg(5), 32'd10, "x5");
        t_Check(f_Reg(6), 32'd5,  "x6");
        t_Check(f_Reg(7), 32'd15, "x7");
        t_Check(dut.u_Core.w_PC, 32'h0040_000C, "PC");

        repeat (40) @(posedge clk_i); #1;   // NOPs: nada mais muda, PC avança
        $display("tb_RVBL_TOP_mock: apos 10 NOPs");
        t_Check(f_Reg(7), 32'd15, "x7 mantido");
        t_Check(dut.u_Core.w_PC, 32'h0040_0034, "PC");

        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
