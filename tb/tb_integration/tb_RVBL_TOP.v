`timescale 1ns/1ps
`include "rvbl2_defines.vh"

/*
 * tb_RVBL_TOP - Testbench de integração do IP ChipInventor RVBL-2
 *
 * Executa o firmware oficial de validação (CCX_Brasil_Edition_Firmware_Stage_2),
 * que está na IMEM, acessando o chip apenas pelos pinos (clk_i, rst_i, rx_i,
 * tx_o, pins_io). Sinais internos são observados por referência hierárquica
 * apenas para log e diagnóstico.
 *
 * Critério oficial (README do firmware):
 *     x4 = 0x00000000 -> PASS      x4 = 0xFFFFFFFF -> FAIL
 *
 * Saídas:
 *   - console : etapas do firmware atingidas/concluídas, resultado, ciclos, CPI,
 *               cobertura das 47 instruções e verificação da DMEM
 *   - tb_RVBL_TOP_trace.log : uma linha por instrução (ciclo, PC, IR,
 *               mnemônico, escrita em rd, acesso à memória)
 *   - tb_RVBL_TOP.vcd
 *
 */
module tb_RVBL_TOP;

    // -------------------------------------------------------------------------
    // Endereços do firmware oficial (obtidos montando firmware.s com o mesmo
    // layout do firmware.txt: .text em 0x0040_0000, .bss em 0x1001_0000)
    // -------------------------------------------------------------------------
    localparam N_STAGES = 10;
    localparam [31:0] A_ALL_GOOD   = 32'h0040_03E8;
    localparam [31:0] A_PASS_LOOP  = 32'h0040_03EC;
    localparam [31:0] A_ERROR      = 32'h0040_03F0;
    localparam [31:0] A_FAIL_LOOP  = 32'h0040_03F4;

    reg [31:0]     r_Stage_Addr [0:N_STAGES-1];
    reg [8*26-1:0] r_Stage_Name [0:N_STAGES-1];

    initial begin
        r_Stage_Addr[0] = 32'h0040_0000; r_Stage_Name[0] = "RV32I ALU";
        r_Stage_Addr[1] = 32'h0040_011C; r_Stage_Name[1] = "RV32I Load/Store";
        r_Stage_Addr[2] = 32'h0040_0184; r_Stage_Name[2] = "RV32I Controle (br/jal)";
        r_Stage_Addr[3] = 32'h0040_0210; r_Stage_Name[3] = "RV32I Registradores (x0)";
        r_Stage_Addr[4] = 32'h0040_0238; r_Stage_Name[4] = "RVBL2 Multiplicacao";
        r_Stage_Addr[5] = 32'h0040_0298; r_Stage_Name[5] = "RVBL2 CRC";
        r_Stage_Addr[6] = 32'h0040_034C; r_Stage_Name[6] = "RVBL2 CRC com memoria";
        r_Stage_Addr[7] = 32'h0040_0378; r_Stage_Name[7] = "RVBL2 Aritmetica integrada";
        r_Stage_Addr[8] = 32'h0040_0394; r_Stage_Name[8] = "RVBL2 Transferencia de mem";
        r_Stage_Addr[9] = A_ALL_GOOD;    r_Stage_Name[9] = "Fim (all_good)";
    end

    // -------------------------------------------------------------------------
    // DUT: acesso somente pelos pinos
    // -------------------------------------------------------------------------
    reg        clk_i = 1'b0;
    reg        rst_i = 1'b1;
    reg        rx_i  = 1'b1;
    wire       tx_o;
    wire [7:0] pins_io;

    always #10 clk_i = ~clk_i;              // 50 MHz (período de 20 ns)

    RVBL_TOP dut (
        .clk_i   (clk_i),
        .rst_i   (rst_i),
        .rx_i    (rx_i),
        .tx_o    (tx_o),
        .pins_io (pins_io)
    );

    // -------------------------------------------------------------------------
    // Sinais internos observados (somente leitura)
    // -------------------------------------------------------------------------
    wire [1:0]  w_State  = dut.u_Core.w_State;
    wire [31:0] w_PC     = dut.u_Core.w_PC;
    wire [31:0] w_IR     = dut.u_Core.w_IR;
    wire        w_RF_We  = dut.u_Core.w_Reg_Write;
    wire [31:0] w_RF_Wd  = dut.u_Core.u_Register_Unit.r_Write_Data;
    wire        w_Mem_We = dut.w_DMEM_we;
    wire [31:0] w_Mem_A  = dut.w_Mem_Address;
    wire [31:0] w_Mem_D  = dut.w_Core_Write_Data;
    wire [3:0]  w_Mem_BW = dut.w_DMEM_Byte_Write;
    wire        w_PC_We  = dut.u_Core.w_PC_Write;
    wire        w_PC_Tgt = dut.u_Core.w_PC_Sel;
    wire [31:0] w_ALU    = dut.u_Core.w_ALU_Result;

    function [31:0] f_Reg(input [4:0] n);
        f_Reg = (n == 0) ? 32'h0 : dut.u_Core.u_Register_Unit.r_Registers[n];
    endfunction

    // -------------------------------------------------------------------------
    // Mini-disassembler: índice (0..46) e mnemônico das instruções avaliadas
    // -------------------------------------------------------------------------
    function integer f_Idx(input [31:0] i);
        reg [6:0] op, f7; reg [2:0] f3;
        begin
            op = i[6:0]; f3 = i[14:12]; f7 = i[31:25]; f_Idx = -1;
            case (op)
                `c_OP_REG:
                    if (f7 == `c_F7_BASE || f7 == `c_F7_ALT)
                        case (f3)
                            3'd0: f_Idx = (f7 == `c_F7_ALT) ? 1 : 0;   // SUB / ADD
                            3'd1: f_Idx = 2;  3'd2: f_Idx = 3;  3'd3: f_Idx = 4;  3'd4: f_Idx = 5;
                            3'd5: f_Idx = (f7 == `c_F7_ALT) ? 7 : 6;   // SRA / SRL
                            3'd6: f_Idx = 8;  3'd7: f_Idx = 9;
                        endcase
                    else if (f7 == `c_F7_MULDIV && f3 <= 3) f_Idx = 37 + f3;   // MUL..MULHU
                    else if (f7 == `c_F7_CRC    && f3 <= 2) f_Idx = 41 + f3;   // CRCB..CRCW
                `c_OP_IMM:
                    case (f3)
                        3'd0: f_Idx = 10; 3'd2: f_Idx = 11; 3'd3: f_Idx = 12; 3'd4: f_Idx = 13;
                        3'd6: f_Idx = 14; 3'd7: f_Idx = 15; 3'd1: f_Idx = 16;
                        3'd5: f_Idx = (f7 == `c_F7_ALT) ? 18 : 17;
                    endcase
                `c_OP_LOAD:   case (f3) 3'd0: f_Idx = 19; 3'd1: f_Idx = 20; 3'd2: f_Idx = 21; 3'd4: f_Idx = 22; 3'd5: f_Idx = 23; endcase
                `c_OP_STORE:  case (f3) 3'd0: f_Idx = 24; 3'd1: f_Idx = 25; 3'd2: f_Idx = 26; endcase
                `c_OP_BRANCH: case (f3) 3'd0: f_Idx = 27; 3'd1: f_Idx = 28; 3'd4: f_Idx = 29;
                                        3'd5: f_Idx = 30; 3'd6: f_Idx = 31; 3'd7: f_Idx = 32; endcase
                `c_OP_JAL:    f_Idx = 33;
                `c_OP_JALR:   f_Idx = 34;
                `c_OP_LUI:    f_Idx = 35;
                `c_OP_AUIPC:  f_Idx = 36;
                `c_OP_FENCE:  f_Idx = 44;
                `c_OP_SYSTEM: f_Idx = (i[31:20] == 12'h001) ? 46 : 45;
            endcase
        end
    endfunction

    reg [8*7-1:0] r_Mnem [0:46];
    initial begin
        r_Mnem[0]="add";   r_Mnem[1]="sub";   r_Mnem[2]="sll";   r_Mnem[3]="slt";   r_Mnem[4]="sltu";
        r_Mnem[5]="xor";   r_Mnem[6]="srl";   r_Mnem[7]="sra";   r_Mnem[8]="or";    r_Mnem[9]="and";
        r_Mnem[10]="addi"; r_Mnem[11]="slti"; r_Mnem[12]="sltiu";r_Mnem[13]="xori"; r_Mnem[14]="ori";
        r_Mnem[15]="andi"; r_Mnem[16]="slli"; r_Mnem[17]="srli"; r_Mnem[18]="srai";
        r_Mnem[19]="lb";   r_Mnem[20]="lh";   r_Mnem[21]="lw";   r_Mnem[22]="lbu";  r_Mnem[23]="lhu";
        r_Mnem[24]="sb";   r_Mnem[25]="sh";   r_Mnem[26]="sw";
        r_Mnem[27]="beq";  r_Mnem[28]="bne";  r_Mnem[29]="blt";  r_Mnem[30]="bge";  r_Mnem[31]="bltu"; r_Mnem[32]="bgeu";
        r_Mnem[33]="jal";  r_Mnem[34]="jalr"; r_Mnem[35]="lui";  r_Mnem[36]="auipc";
        r_Mnem[37]="mul";  r_Mnem[38]="mulh"; r_Mnem[39]="mulhsu"; r_Mnem[40]="mulhu";
        r_Mnem[41]="crcb"; r_Mnem[42]="crch"; r_Mnem[43]="crcw";
        r_Mnem[44]="fence";r_Mnem[45]="ecall";r_Mnem[46]="ebreak";
    end

    // -------------------------------------------------------------------------
    // Monitor: trace por instrução, etapas e cobertura
    // -------------------------------------------------------------------------
    integer    fd_trace;
    integer    n_cycles = 0, n_instr = 0, i, idx;
    integer    r_Stage_Hit [0:N_STAGES-1];          // ciclo em que a etapa começou (-1 = não)
    integer    r_Cover     [0:46];                  // vezes que cada instrução executou
    integer    last_stage = -1;
    reg [31:0] r_Exec_PC, r_Exec_IR;
    reg [8*48-1:0] r_Effect;
    reg [8*24-1:0] r_Jump;
    reg        quiet;

    initial begin
        for (i = 0; i < N_STAGES; i = i + 1) r_Stage_Hit[i] = -1;
        for (i = 0; i < 47; i = i + 1)       r_Cover[i] = 0;
        r_Effect = ""; r_Jump = "";
    end

    always @(posedge clk_i) if (!rst_i) begin
        n_cycles = n_cycles + 1;

        // Entrada em uma etapa do firmware (o PC é estável no FETCH)
        if (w_State == `c_ST_FETCH)
            for (i = 0; i < N_STAGES; i = i + 1)
                if (w_PC == r_Stage_Addr[i] && r_Stage_Hit[i] < 0) begin
                    r_Stage_Hit[i] = n_cycles;
                    last_stage = i;
                    $display("[ciclo %5d] etapa %0d iniciada: %0s (PC=%h)", n_cycles, i + 1, r_Stage_Name[i], w_PC);
                end

        // No EXEC o IR é válido: guarda PC/IR da instrução em execução
        if (w_State == `c_ST_EXEC) begin
            r_Exec_PC = w_PC; r_Exec_IR = w_IR; r_Effect = ""; r_Jump = "";
            idx = f_Idx(w_IR);
            if (idx >= 0) r_Cover[idx] = r_Cover[idx] + 1;
            n_instr = n_instr + 1;
        end

        // Efeitos visíveis (escrita em rd, store, load)
        if (w_RF_We && w_IR[11:7] != 0)
            $sformat(r_Effect, "x%0d <= %h", w_IR[11:7], w_RF_Wd);
        if (w_Mem_We)
            $sformat(r_Effect, "M[%h] <= %h (bw=%b)", w_Mem_A, w_Mem_D, w_Mem_BW);
        if (w_PC_We && w_PC_Tgt)
            $sformat(r_Jump, "  -> salto para %h", {w_ALU[31:1], 1'b0});

        // Fim da instrução (próximo estado será FETCH): escreve uma linha no trace
        if ((w_State == `c_ST_WB) ||
            (w_State == `c_ST_EXEC && dut.u_Core.u_Control_Unit.r_Next_State == `c_ST_FETCH)) begin
            idx = f_Idx(r_Exec_IR);
            $fdisplay(fd_trace, "%6d  PC=%h  IR=%h  %-7s  %0s%0s", n_cycles, r_Exec_PC, r_Exec_IR,
                      (idx >= 0) ? r_Mnem[idx] : "???", r_Effect, r_Jump);
            if (!quiet)
                $display("%6d  PC=%h  IR=%h  %-7s  %0s%0s", n_cycles, r_Exec_PC, r_Exec_IR,
                         (idx >= 0) ? r_Mnem[idx] : "???", r_Effect, r_Jump);
        end
    end

    // -------------------------------------------------------------------------
    // Verificação da DMEM ao final (efeitos esperados do firmware)
    // -------------------------------------------------------------------------
    integer mem_errors = 0;
    task t_Mem(input [31:0] addr, input [31:0] mask, input [31:0] exp, input [8*28-1:0] name);
        reg [31:0] got;
        begin
            got = dut.u_DMEM.r_Contents[addr[12:2]];
            if ((got & mask) !== (exp & mask)) begin
                mem_errors = mem_errors + 1;
                $display("  [ERRO] %0s: M[%h] = %h (esperado %h, mascara %h)", name, addr, got, exp, mask);
            end else
                $display("  [ok]   %0s: M[%h] = %h", name, addr, got & mask);
        end
    endtask

    // -------------------------------------------------------------------------
    // Controle da simulação
    // -------------------------------------------------------------------------
    integer timeout, covered, end_cycle;
    reg     finished;
    reg [31:0] x4;

    initial begin
        quiet = $test$plusargs("QUIET");
        if (!$value$plusargs("TIMEOUT=%d", timeout)) timeout = 20000;
        if (!$test$plusargs("NOVCD")) begin
            $dumpfile("tb_RVBL_TOP.vcd");
            $dumpvars(0, tb_RVBL_TOP);
        end
        fd_trace = $fopen("tb_RVBL_TOP_trace.log", "w");
        $fdisplay(fd_trace, " ciclo  PC          IR            instr    efeito");

        $display("==============================================================");
        $display(" tb_RVBL_TOP - firmware oficial CCX Brasil Edition (Stage 2)");
        $display("==============================================================");

        // Reset por 3 ciclos
        repeat (3) @(posedge clk_i);
        #1 rst_i = 1'b0;

        // Executa até o laço final (PASS ou FAIL) ou timeout
        finished = 1'b0;
        while (!finished && n_cycles < timeout) begin
            @(posedge clk_i); #1;
            if (w_State == `c_ST_FETCH && (w_PC == A_PASS_LOOP || w_PC == A_FAIL_LOOP))
                finished = 1'b1;
        end
        end_cycle = n_cycles;
        repeat (8) @(posedge clk_i);           // algumas voltas no laço final
        #1 x4 = f_Reg(5'd4);

        // ---------------- Relatório ----------------
        $display("--------------------------------------------------------------");
        $display(" Etapas do firmware");
        for (i = 0; i < N_STAGES - 1; i = i + 1) begin
            if (r_Stage_Hit[i] < 0)
                $display("  %2d. %-26s nao atingida", i + 1, r_Stage_Name[i]);
            else if ((i + 1 < N_STAGES && r_Stage_Hit[i + 1] >= 0) || (i == last_stage && x4 == 32'h0 && finished))
                $display("  %2d. %-26s CONCLUIDA  (inicio no ciclo %0d)", i + 1, r_Stage_Name[i], r_Stage_Hit[i]);
            else
                $display("  %2d. %-26s FALHOU     (inicio no ciclo %0d)", i + 1, r_Stage_Name[i], r_Stage_Hit[i]);
        end

        covered = 0;
        for (i = 0; i < 47; i = i + 1) if (r_Cover[i] > 0) covered = covered + 1;
        $display("--------------------------------------------------------------");
        $display(" Instrucoes executadas : %0d", n_instr);
        $display(" Ciclos                : %0d (CPI medio = %0.2f)", end_cycle, (n_instr > 0) ? 1.0 * end_cycle / n_instr : 0.0);
        $display(" Cobertura da ISA      : %0d de 47 instrucoes distintas executadas", covered);
        $write  ("   nao executadas pelo firmware:");
        for (i = 0; i < 47; i = i + 1) if (r_Cover[i] == 0) $write(" %0s", r_Mnem[i]);
        $display("");

        $display("--------------------------------------------------------------");
        $display(" DMEM ao final");
        t_Mem(32'h1001_0000, 32'hFFFF_FFFF, 32'h1234_5678, "sw  0x12345678 (test_ram+0)");
        t_Mem(32'h1001_0004, 32'h0000_FFFF, 32'h0000_AABB, "sh  0xAABB     (test_ram+4)");
        t_Mem(32'h1001_0008, 32'h0000_00FF, 32'h0000_00CC, "sb  0xCC       (test_ram+8)");
        t_Mem(32'h1001_0010, 32'hFFFF_FFFF, 32'h1111_1111, "copia palavra 0 (dest_data)");
        t_Mem(32'h1001_0014, 32'hFFFF_FFFF, 32'h2222_2222, "copia palavra 1");
        t_Mem(32'h1001_0018, 32'hFFFF_FFFF, 32'h3333_3333, "copia palavra 2");

        $display("--------------------------------------------------------------");
        $display(" Pinos: tx_o = %b, pins_io = %b", tx_o, pins_io);
        $display(" Registrador x4 = %h", x4);
        $display("==============================================================");
        if (!finished)
            $display(" RESULTADO: TIMEOUT apos %0d ciclos (PC = %h)", n_cycles, w_PC);
        else if (x4 == 32'h0000_0000 && mem_errors == 0)
            $display(" RESULTADO: PASS  (x4 = 0x00000000)");
        else if (x4 == 32'h0000_0000)
            $display(" RESULTADO: FAIL  (x4 = 0, mas %0d erro(s) na DMEM)", mem_errors);
        else
            $display(" RESULTADO: FAIL  (x4 = %h)", x4);
        $display("==============================================================");
        $display(" Trace: tb_RVBL_TOP_trace.log");

        $fclose(fd_trace);
        if (finished && x4 == 32'h0 && mem_errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule
