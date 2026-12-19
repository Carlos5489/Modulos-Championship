`timescale 1ns/1ps

// Testbench unitário: CONTROL_UNIT
// Versão standalone para ChipInventor (sem .vh, COM functions)
// Para cada instrução, mantém o IR fixo e percorre a FSM a partir do FETCH,
// conferindo em cada estado os sinais de controle e a sequência de estados.
module testbench;

    // -------------------------------------------------------------------------
    // Constantes locais (substituem rvbl2_defines.vh)
    // -------------------------------------------------------------------------
    localparam [31:0] c_IR_NOP = 32'h0000_0013;

    // Opcodes
    localparam [6:0] c_OP_LUI    = 7'b0110111;
    localparam [6:0] c_OP_AUIPC  = 7'b0010111;
    localparam [6:0] c_OP_JAL    = 7'b1101111;
    localparam [6:0] c_OP_JALR   = 7'b1100111;
    localparam [6:0] c_OP_BRANCH = 7'b1100011;
    localparam [6:0] c_OP_LOAD   = 7'b0000011;
    localparam [6:0] c_OP_STORE  = 7'b0100011;
    localparam [6:0] c_OP_IMM    = 7'b0010011;
    localparam [6:0] c_OP_REG    = 7'b0110011;

    // funct7
    localparam [6:0] c_F7_BASE   = 7'b0000000;
    localparam [6:0] c_F7_ALT    = 7'b0100000;
    localparam [6:0] c_F7_MULDIV = 7'b0000001;
    localparam [6:0] c_F7_CRC    = 7'b1000000;

    // funct3
    localparam [2:0] c_F3_ADD_SUB = 3'b000;
    localparam [2:0] c_F3_SLL     = 3'b001;
    localparam [2:0] c_F3_SLT     = 3'b010;
    localparam [2:0] c_F3_SLTU    = 3'b011;
    localparam [2:0] c_F3_XOR     = 3'b100;
    localparam [2:0] c_F3_SRL_SRA = 3'b101;
    localparam [2:0] c_F3_OR      = 3'b110;
    localparam [2:0] c_F3_AND     = 3'b111;

    localparam [2:0] c_F3_BEQ     = 3'b000;
    localparam [2:0] c_F3_BNE     = 3'b001;
    localparam [2:0] c_F3_BLT     = 3'b100;
    localparam [2:0] c_F3_BGE     = 3'b101;
    localparam [2:0] c_F3_BLTU    = 3'b110;
    localparam [2:0] c_F3_BGEU    = 3'b111;

    localparam [2:0] c_F3_LB      = 3'b000;
    localparam [2:0] c_F3_LH      = 3'b001;
    localparam [2:0] c_F3_LW      = 3'b010;
    localparam [2:0] c_F3_LBU     = 3'b100;
    localparam [2:0] c_F3_LHU     = 3'b101;
    localparam [2:0] c_F3_SB      = 3'b000;
    localparam [2:0] c_F3_SH      = 3'b001;
    localparam [2:0] c_F3_SW      = 3'b010;

    localparam [2:0] c_F3_MUL     = 3'b000;
    localparam [2:0] c_F3_MULH    = 3'b001;
    localparam [2:0] c_F3_MULHSU  = 3'b010;
    localparam [2:0] c_F3_MULHU   = 3'b011;

    localparam [2:0] c_F3_CRCB    = 3'b000;
    localparam [2:0] c_F3_CRCH    = 3'b001;
    localparam [2:0] c_F3_CRCW    = 3'b010;

    localparam [2:0] c_F3_JALR    = 3'b000;

    // ULA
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

    // MULT
    localparam [3:0] c_MULT_MUL    = 4'h0;
    localparam [3:0] c_MULT_MULH   = 4'h1;
    localparam [3:0] c_MULT_MULHSU = 4'h2;
    localparam [3:0] c_MULT_MULHU  = 4'h3;

    // CRC
    localparam [3:0] c_CRC_CRCB   = 4'h0;
    localparam [3:0] c_CRC_CRCH   = 4'h1;
    localparam [3:0] c_CRC_CRCW   = 4'h2;

    // Estados FSM
    localparam [1:0] c_ST_FETCH  = 2'd0;
    localparam [1:0] c_ST_DECODE = 2'd1;
    localparam [1:0] c_ST_EXEC   = 2'd2;
    localparam [1:0] c_ST_WB     = 2'd3;

    // Seletores
    localparam c_ADDR_SEL_PC  = 1'b0;
    localparam c_ADDR_SEL_ALU = 1'b1;

    localparam RS1 = 1'b0, PC = 1'b1, RS2 = 1'b0, IMM = 1'b1;
    localparam P4  = 1'b0, TG = 1'b1;
    localparam [2:0] WALU = 3'b000, WPC  = 3'b001, WMEM = 3'b010,
                     WMUL = 3'b011, WCRC = 3'b100;

    // -------------------------------------------------------------------------
    // Sinais do testbench
    // -------------------------------------------------------------------------
    reg         r_Clk   = 1'b0;
    reg         r_Rst   = 1'b1;
    reg  [31:0] r_Instr = c_IR_NOP;
    reg         r_Taken = 1'b0;

    wire        w_Addr_Sel, w_Oe, w_We, w_IR_We, w_PC_We, w_PC_Sel, w_RF_We, w_Src_A, w_Src_B;
    wire [2:0]  w_Op_Size, w_WB_Sel;
    wire [3:0]  w_ALU_Sel, w_Mult_Sel, w_CRC_Sel;
    wire [1:0]  w_State;

    always #5 r_Clk = ~r_Clk;

    top dut (
        .i_Instruction(r_Instr), .i_Taken(r_Taken), .i_Clk(r_Clk), .i_Rst(r_Rst),
        .o_Address_Sel(w_Addr_Sel), .o_Output_Enable(w_Oe), .o_Mem_Write_Enable(w_We), .o_Op_Size(w_Op_Size),
        .o_IR_Write_Enable(w_IR_We), .o_PC_Write(w_PC_We), .o_PC_Sel(w_PC_Sel),
        .o_Reg_Write_Enable(w_RF_We), .o_Write_Back_Sel(w_WB_Sel),
        .o_Src_A_Sel(w_Src_A), .o_Src_B_Sel(w_Src_B), .o_ALU_Sel(w_ALU_Sel),
        .o_Mult_Sel(w_Mult_Sel), .o_CRC_Sel(w_CRC_Sel), .o_State(w_State)
    );

    integer errors = 0, checks = 0, n_instr = 0;

    // ---- Codificadores ----
    function [31:0] R(input [6:0] f7, input [2:0] f3);
        R = {f7, 5'd2, 5'd1, f3, 5'd3, c_OP_REG};
    endfunction
    function [31:0] I(input [11:0] imm, input [2:0] f3, input [6:0] op);
        I = {imm, 5'd1, f3, 5'd3, op};
    endfunction
    function [31:0] S(input [2:0] f3);
        S = {7'd0, 5'd2, 5'd1, f3, 5'd8, c_OP_STORE};
    endfunction
    function [31:0] B(input [2:0] f3);
        B = {7'd0, 5'd2, 5'd1, f3, 5'd16, c_OP_BRANCH};
    endfunction

    task t_Check(input [31:0] got, input [31:0] exp, input [8*20-1:0] name);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: instr=%h estado=%0d -> %h (esperado %h)", name, r_Instr, w_State, got, exp);
            end
        end
    endtask

    task t_Run(input [31:0] instr, input taken,
               input is_ld, input is_st, input is_br, input wr,
               input [2:0] wb, input sa, input sb, input [3:0] alu, input psel,
               input [8*16-1:0] name);
        reg short;
        begin
            n_instr = n_instr + 1;
            r_Instr = instr; r_Taken = taken;
            short = is_st | is_br;
            #1;
            // ---------- FETCH ----------
            t_Check(w_State,    c_ST_FETCH,     "estado FETCH");
            t_Check(w_Addr_Sel, c_ADDR_SEL_PC,  "FETCH addr=PC");
            t_Check(w_Oe,       1'b1,           "FETCH oe");
            t_Check({w_We, w_IR_We, w_PC_We, w_RF_We}, 4'b0, "FETCH we/ir/pc/rf");
            // decodificação estática (independe do estado)
            t_Check(w_WB_Sel,   wb,    "wb_sel");
            t_Check(w_Src_A,    sa,    "src_a");
            t_Check(w_Src_B,    sb,    "src_b");
            t_Check(w_ALU_Sel,  alu,   "alu_sel");
            t_Check(w_PC_Sel,   psel,  "pc_sel");
            t_Check(w_Op_Size,  instr[14:12], "op_size");
            @(posedge r_Clk); #1;
            // ---------- DECODE ----------
            t_Check(w_State,    c_ST_DECODE,    "estado DECODE");
            t_Check(w_Addr_Sel, c_ADDR_SEL_PC,  "DECODE addr=PC");
            t_Check(w_IR_We,    1'b1,           "DECODE ir_we");
            t_Check({w_Oe, w_We, w_PC_We, w_RF_We}, 4'b0, "DECODE oe/we/pc/rf");
            @(posedge r_Clk); #1;
            // ---------- EXEC ----------
            t_Check(w_State,    c_ST_EXEC,      "estado EXEC");
            t_Check(w_Addr_Sel, c_ADDR_SEL_ALU, "EXEC addr=ULA");
            t_Check(w_Oe,       is_ld,          "EXEC oe");
            t_Check(w_We,       is_st,          "EXEC we");
            t_Check(w_PC_We,    short,          "EXEC pc_we");
            t_Check({w_IR_We, w_RF_We}, 2'b0,   "EXEC ir/rf");
            @(posedge r_Clk); #1;
            // ---------- WB ----------
            if (!short) begin
                t_Check(w_State,    c_ST_WB,        "estado WB");
                t_Check(w_Addr_Sel, c_ADDR_SEL_ALU, "WB addr=ULA");
                t_Check(w_PC_We,    1'b1,           "WB pc_we");
                t_Check(w_RF_We,    wr,             "WB rf_we");
                t_Check({w_Oe, w_We, w_IR_We}, 3'b0, "WB oe/we/ir");
                @(posedge r_Clk); #1;
            end
            t_Check(w_State, c_ST_FETCH, "volta ao FETCH");
            r_Instr = c_IR_NOP;
        end
    endtask

    initial begin
        $dumpfile("testbench.vcd");
        $dumpvars(0, testbench);
        repeat (2) @(posedge r_Clk); #1 r_Rst = 1'b0;

        //            instr                           tk ld st br wr  wb    sa   sb   alu           psel
        // ---- Tipo R (base) ----
        t_Run(R(c_F7_BASE, c_F3_ADD_SUB),             0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_ADD,    P4, "ADD");
        t_Run(R(c_F7_ALT,  c_F3_ADD_SUB),             0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_SUB,    P4, "SUB");
        t_Run(R(c_F7_BASE, c_F3_SLL),                 0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_SLL,    P4, "SLL");
        t_Run(R(c_F7_BASE, c_F3_SLT),                 0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_SLT,    P4, "SLT");
        t_Run(R(c_F7_BASE, c_F3_SLTU),                0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_SLTU,   P4, "SLTU");
        t_Run(R(c_F7_BASE, c_F3_XOR),                 0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_XOR,    P4, "XOR");
        t_Run(R(c_F7_BASE, c_F3_SRL_SRA),             0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_SRL,    P4, "SRL");
        t_Run(R(c_F7_ALT,  c_F3_SRL_SRA),             0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_SRA,    P4, "SRA");
        t_Run(R(c_F7_BASE, c_F3_OR),                  0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_OR,     P4, "OR");
        t_Run(R(c_F7_BASE, c_F3_AND),                 0, 0, 0, 0, 1, WALU, RS1, RS2, c_ALU_AND,    P4, "AND");
        // ---- Tipo I (aritméticas) - imediatos com bit 10 = 1 NÃO podem virar SUB ----
        t_Run(I(12'hDEF, c_F3_ADD_SUB, c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_ADD,    P4, "ADDI -529");
        t_Run(I(12'h7FF, c_F3_SLT,     c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_SLT,    P4, "SLTI");
        t_Run(I(12'hFFF, c_F3_SLTU,    c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_SLTU,   P4, "SLTIU");
        t_Run(I(12'h400, c_F3_XOR,     c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_XOR,    P4, "XORI");
        t_Run(I(12'h700, c_F3_OR,      c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_OR,     P4, "ORI");
        t_Run(I(12'h4F0, c_F3_AND,     c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_AND,    P4, "ANDI");
        t_Run(I(12'h004, c_F3_SLL,     c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_SLL,    P4, "SLLI");
        t_Run(I(12'h004, c_F3_SRL_SRA, c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_SRL,    P4, "SRLI");
        t_Run(I(12'h404, c_F3_SRL_SRA, c_OP_IMM),     0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_SRA,    P4, "SRAI");
        // ---- Loads ----
        t_Run(I(12'h008, c_F3_LB,  c_OP_LOAD),        0, 1, 0, 0, 1, WMEM, RS1, IMM, c_ALU_ADD,    P4, "LB");
        t_Run(I(12'h008, c_F3_LH,  c_OP_LOAD),        0, 1, 0, 0, 1, WMEM, RS1, IMM, c_ALU_ADD,    P4, "LH");
        t_Run(I(12'hFFC, c_F3_LW,  c_OP_LOAD),        0, 1, 0, 0, 1, WMEM, RS1, IMM, c_ALU_ADD,    P4, "LW");
        t_Run(I(12'h008, c_F3_LBU, c_OP_LOAD),        0, 1, 0, 0, 1, WMEM, RS1, IMM, c_ALU_ADD,    P4, "LBU");
        t_Run(I(12'h008, c_F3_LHU, c_OP_LOAD),        0, 1, 0, 0, 1, WMEM, RS1, IMM, c_ALU_ADD,    P4, "LHU");
        // ---- Stores (3 ciclos) ----
        t_Run(S(c_F3_SB),                             0, 0, 1, 0, 0, WALU, RS1, IMM, c_ALU_ADD,    P4, "SB");
        t_Run(S(c_F3_SH),                             0, 0, 1, 0, 0, WALU, RS1, IMM, c_ALU_ADD,    P4, "SH");
        t_Run(S(c_F3_SW),                             0, 0, 1, 0, 0, WALU, RS1, IMM, c_ALU_ADD,    P4, "SW");
        // ---- Branches (3 ciclos), tomado e não tomado ----
        t_Run(B(c_F3_BEQ),                            1, 0, 0, 1, 0, WALU, PC,  IMM, c_ALU_ADD,    TG, "BEQ tomado");
        t_Run(B(c_F3_BEQ),                            0, 0, 0, 1, 0, WALU, PC,  IMM, c_ALU_ADD,    P4, "BEQ nao tomado");
        t_Run(B(c_F3_BNE),                            1, 0, 0, 1, 0, WALU, PC,  IMM, c_ALU_ADD,    TG, "BNE");
        t_Run(B(c_F3_BLT),                            1, 0, 0, 1, 0, WALU, PC,  IMM, c_ALU_ADD,    TG, "BLT");
        t_Run(B(c_F3_BGE),                            0, 0, 0, 1, 0, WALU, PC,  IMM, c_ALU_ADD,    P4, "BGE");
        t_Run(B(c_F3_BLTU),                           1, 0, 0, 1, 0, WALU, PC,  IMM, c_ALU_ADD,    TG, "BLTU");
        t_Run(B(c_F3_BGEU),                           0, 0, 0, 1, 0, WALU, PC,  IMM, c_ALU_ADD,    P4, "BGEU");
        // ---- Saltos ----
        t_Run({20'h00020, 5'd1, c_OP_JAL},            0, 0, 0, 0, 1, WPC,  PC,  IMM, c_ALU_ADD,    TG, "JAL");
        t_Run(I(12'h000, c_F3_JALR, c_OP_JALR),       0, 0, 0, 0, 1, WPC,  RS1, IMM, c_ALU_ADD,    TG, "JALR");
        // ---- Upper immediate ----
        t_Run({20'h12345, 5'd5, c_OP_LUI},            0, 0, 0, 0, 1, WALU, RS1, IMM, c_ALU_PASS_B, P4, "LUI");
        t_Run({20'h00001, 5'd5, c_OP_AUIPC},          0, 0, 0, 0, 1, WALU, PC,  IMM, c_ALU_ADD,    P4, "AUIPC");
        // ---- Zmmul ----
        t_Run(R(c_F7_MULDIV, c_F3_MUL),               0, 0, 0, 0, 1, WMUL, RS1, RS2, c_ALU_ADD,    P4, "MUL");
        t_Check(w_Mult_Sel, c_MULT_MUL, "mult_sel MUL");
        t_Run(R(c_F7_MULDIV, c_F3_MULH),              0, 0, 0, 0, 1, WMUL, RS1, RS2, c_ALU_ADD,    P4, "MULH");
        t_Run(R(c_F7_MULDIV, c_F3_MULHSU),            0, 0, 0, 0, 1, WMUL, RS1, RS2, c_ALU_ADD,    P4, "MULHSU");
        t_Run(R(c_F7_MULDIV, c_F3_MULHU),             0, 0, 0, 0, 1, WMUL, RS1, RS2, c_ALU_ADD,    P4, "MULHU");
        // ---- Xicrc ----
        t_Run(R(c_F7_CRC, c_F3_CRCB),                 0, 0, 0, 0, 1, WCRC, RS1, RS2, c_ALU_ADD,    P4, "CRCB");
        t_Run(R(c_F7_CRC, c_F3_CRCH),                 0, 0, 0, 0, 1, WCRC, RS1, RS2, c_ALU_ADD,    P4, "CRCH");
        t_Run(R(c_F7_CRC, c_F3_CRCW),                 0, 0, 0, 0, 1, WCRC, RS1, RS2, c_ALU_ADD,    P4, "CRCW");
        // ---- Sistema / inválidas: NOP ----
        t_Run(32'h0FF0_000F,                          0, 0, 0, 0, 0, WALU, RS1, IMM, c_ALU_ADD,    P4, "FENCE");
        t_Run(32'h0000_0073,                          0, 0, 0, 0, 0, WALU, RS1, IMM, c_ALU_ADD,    P4, "ECALL");
        t_Run(32'h0010_0073,                          0, 0, 0, 0, 0, WALU, RS1, IMM, c_ALU_ADD,    P4, "EBREAK");
        t_Run(R(c_F7_MULDIV, 3'b100),                 0, 0, 0, 0, 0, WALU, RS1, RS2, c_ALU_ADD,    P4, "DIV (nao suportada)");
        t_Run(R(c_F7_CRC,    3'b011),                 0, 0, 0, 0, 0, WALU, RS1, RS2, c_ALU_ADD,    P4, "CRC invalida");
        t_Run(R(7'b0000010,  c_F3_ADD_SUB),           0, 0, 0, 0, 0, WALU, RS1, RS2, c_ALU_ADD,    P4, "funct7 invalido");
        t_Run(32'hFFFF_FFFF,                          0, 0, 0, 0, 0, WALU, RS1, IMM, c_ALU_ADD,    P4, "opcode invalido");

        // ---- Seletores do MULT e do CRC (decodificação estática) ----
        r_Instr = R(c_F7_MULDIV, c_F3_MULHSU); #1; t_Check(w_Mult_Sel, c_MULT_MULHSU, "mult_sel MULHSU");
        r_Instr = R(c_F7_MULDIV, c_F3_MULHU);  #1; t_Check(w_Mult_Sel, c_MULT_MULHU,  "mult_sel MULHU");
        r_Instr = R(c_F7_CRC, c_F3_CRCH);      #1; t_Check(w_CRC_Sel,  c_CRC_CRCH,    "crc_sel CRCH");
        r_Instr = R(c_F7_CRC, c_F3_CRCW);      #1; t_Check(w_CRC_Sel,  c_CRC_CRCW,    "crc_sel CRCW");

        // ---- Reset no meio da instrução volta ao FETCH ----
        r_Instr = I(12'h008, c_F3_LW, c_OP_LOAD);
        repeat (2) @(posedge r_Clk); #1;
        r_Rst = 1'b1; @(posedge r_Clk); #1;
        t_Check(w_State, c_ST_FETCH, "reset -> FETCH");

        $display("tb_CONTROL_UNIT: %0d instrucoes, %0d verificacoes, %0d erros", n_instr, checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule