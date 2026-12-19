`timescale 1ns/1ps
`include "rvbl2_defines.vh"

// Testbench unitário: LSU (alinhamento, extensão de sinal/zero e byte_write)
module tb_LSU;

    reg  [31:0] r_Core_Data, r_Core_Addr, r_Mem_Rdata;
    reg  [2:0]  r_Op;
    wire [31:0] w_Mem_Wdata, w_Load, w_Mem_Addr;
    wire [3:0]  w_BW;

    LSU dut (
        .core_data_o(r_Core_Data), .core_address_o(r_Core_Addr), .mem_data_o(r_Mem_Rdata),
        .mem_data_i(w_Mem_Wdata), .core_data_i(w_Load), .mem_address_i(w_Mem_Addr),
        .op_size_o(r_Op), .byte_write_i(w_BW)
    );

    integer errors = 0, checks = 0, i, f;

    task t_Check(input [31:0] got, input [31:0] exp, input [8*20-1:0] name);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: op=%b addr=%h rdata=%h wdata_in=%h -> %h (esperado %h)",
                         name, r_Op, r_Core_Addr, r_Mem_Rdata, r_Core_Data, got, exp);
            end
        end
    endtask

    // ---- Modelos ----
    function [31:0] f_Load(input [2:0] op, input [1:0] off, input [31:0] w);
        reg [31:0] sh;
        begin
            sh = w >> (8 * off);
            case (op)
                `c_F3_LB:  f_Load = {{24{sh[7]}},  sh[7:0]};
                `c_F3_LH:  f_Load = {{16{sh[15]}}, sh[15:0]};
                `c_F3_LW:  f_Load = w;
                `c_F3_LBU: f_Load = {24'b0, sh[7:0]};
                `c_F3_LHU: f_Load = {16'b0, sh[15:0]};
                default:   f_Load = 32'b0;
            endcase
        end
    endfunction

    function [35:0] f_Store(input [2:0] op, input [1:0] off, input [31:0] d);  // {bw, wdata}
        begin
            case (op)
                `c_F3_SB: f_Store = {4'b0001 << off, ({24'b0, d[7:0]}  << (8 * off))};
                `c_F3_SH: f_Store = {4'b0011 << off, ({16'b0, d[15:0]} << (8 * off))};
                `c_F3_SW: f_Store = {4'b1111, d};
                default:  f_Store = 36'b0;
            endcase
        end
    endfunction

    task t_Apply(input [2:0] op, input [31:0] addr, input [31:0] rdata, input [31:0] wdata);
        begin
            r_Op = op; r_Core_Addr = addr; r_Mem_Rdata = rdata; r_Core_Data = wdata; #1;
        end
    endtask

    initial begin
        $dumpfile("tb_LSU.vcd");
        $dumpvars(0, tb_LSU);

        // ---- Exemplo do Block Guide: palavra 0xF4F3F2F1 em 0x1001_0000 ----
        t_Apply(`c_F3_LBU, 32'h1001_0000, 32'hF4F3_F2F1, 0); t_Check(w_Load, 32'h0000_00F1, "lbu guia");
        t_Apply(`c_F3_LB,  32'h1001_0000, 32'hF4F3_F2F1, 0); t_Check(w_Load, 32'hFFFF_FFF1, "lb guia");
        t_Apply(`c_F3_LHU, 32'h1001_0000, 32'hF4F3_F2F1, 0); t_Check(w_Load, 32'h0000_F2F1, "lhu guia");
        t_Apply(`c_F3_LH,  32'h1001_0000, 32'hF4F3_F2F1, 0); t_Check(w_Load, 32'hFFFF_F2F1, "lh guia");
        t_Apply(`c_F3_LW,  32'h1001_0000, 32'hF4F3_F2F1, 0); t_Check(w_Load, 32'hF4F3_F2F1, "lw guia");
        t_Apply(`c_F3_LBU, 32'h1001_0002, 32'hF4F3_F2F1, 0); t_Check(w_Load, 32'h0000_00F3, "lbu +2 guia");
        // Store do guia: 0x12 em 0x1001_0002 -> bw = 0100, dado na posição do byte 2
        t_Apply(`c_F3_SB,  32'h1001_0002, 0, 32'h0000_0012);
        t_Check({28'b0, w_BW}, 32'b0100, "sb bw guia");
        t_Check(w_Mem_Wdata & 32'h00FF_0000, 32'h0012_0000, "sb dado guia");
        t_Check(w_Mem_Addr, 32'h1001_0000, "addr alinhado");

        // ---- Aleatórios: todas as operações e deslocamentos ----
        for (i = 0; i < 20000; i = i + 1) begin
            f = i % 8;
            t_Apply(f[2:0], $random, $random, $random);
            t_Check(w_Mem_Addr, {r_Core_Addr[31:2], 2'b00}, "mem_address");
            if (f == 0 || f == 1 || f == 2 || f == 4 || f == 5) begin
                // Load: só os alinhamentos válidos (LH/LHU em múltiplo de 2, LW em múltiplo de 4)
                if (!((f == 1 || f == 5) && r_Core_Addr[0]) && !(f == 2 && r_Core_Addr[1:0] != 0))
                    t_Check(w_Load, f_Load(f[2:0], r_Core_Addr[1:0], r_Mem_Rdata), "load");
            end
            if (f <= 2) begin
                // Store: confere bw e apenas os bytes habilitados do dado
                if (!(f == 1 && r_Core_Addr[0]) && !(f == 2 && r_Core_Addr[1:0] != 0)) begin
                    t_Check({28'b0, w_BW}, {28'b0, f_Store(f[2:0], r_Core_Addr[1:0], r_Core_Data) >> 32}, "store bw");
                    t_Check(w_Mem_Wdata & {{8{w_BW[3]}}, {8{w_BW[2]}}, {8{w_BW[1]}}, {8{w_BW[0]}}},
                            f_Store(f[2:0], r_Core_Addr[1:0], r_Core_Data), "store dado");
                end
            end
            else begin
                t_Check({28'b0, w_BW}, 32'b0, "bw=0 fora de store");
            end
        end

        $display("tb_LSU: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
