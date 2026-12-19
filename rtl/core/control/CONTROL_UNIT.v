`include "rvbl2_defines.vh"

/*
 * CONTROL_UNIT
 * Unidade de Controle do núcleo RISC-V multi-ciclo (RV32I_Zmmul_Xicrc)
 *
 * FSM de 4 estados (Block Guide, seção 3.2). IMEM e DMEM têm leitura
 * SÍNCRONA (endereço no ciclo N, dado no ciclo N+1), por isso:
 *
 *   FETCH  : endereço = PC, oe = 1            -> IMEM registra a instrução
 *   DECODE : endereço = PC                    -> instrução em data_o; IR <- data_o
 *   EXEC   : IR válido -> banco, imediato, ULA/MULT/CRC calculam
 *            load : endereço = ULA, oe = 1    -> DMEM registra o dado
 *            store: endereço = ULA, we = 1    -> DMEM escreve; PC <- PC+4  (fim)
 *            branch: PC <- alvo ou PC+4                                     (fim)
 *   WB     : endereço = ULA (mantido, a LSU usa addr[1:0] no load)
 *            rd <- resultado; PC <- PC+4 ou alvo (JAL/JALR)
 *
 * Ciclos por instrução: branch e store = 3; demais = 4.
 *
 * Instruções FENCE, ECALL, EBREAK e opcodes/funct inválidos são executados
 * como NOP (não escrevem em rd nem na memória; PC <- PC+4).
 */

module CONTROL_UNIT (
    input  [31:0] i_Instruction,               // saída do IR
    input         i_Taken,                     // BRANCH_CMP: desvio tomado
    input         i_Clk,
    input         i_Rst,

    // Barramento de memória
    output        o_Address_Sel,               // `c_ADDR_SEL_PC / `c_ADDR_SEL_ALU
    output        o_Output_Enable,             // oe para o ADDR_DECODER
    output        o_Mem_Write_Enable,          // we para o ADDR_DECODER (store)
    output [2:0]  o_Op_Size,                   // funct3 -> LSU

    // REGISTER_UNIT
    output        o_IR_Write_Enable,
    output        o_PC_Write,
    output        o_PC_Sel,                    // `c_PC_SEL_PLUS4 / `c_PC_SEL_TARGET
    output        o_Reg_Write_Enable,
    output reg [`c_WB_SEL_W-1:0]   o_Write_Back_Sel,

    // Datapath
    output        o_Src_A_Sel,                 // `c_SRC_A_RS1 / `c_SRC_A_PC
    output        o_Src_B_Sel,                 // `c_SRC_B_RS2 / `c_SRC_B_IMM
    output reg [`c_ALU_SEL_W-1:0]  o_ALU_Sel,
    output reg [`c_MULT_SEL_W-1:0] o_Mult_Sel,
    output reg [`c_CRC_SEL_W-1:0]  o_CRC_Sel,

    // Depuração / testbench
    output [`c_STATE_W-1:0]        o_State
);

    // -------------------------------------------------------------------------
    // Campos da instrução
    // -------------------------------------------------------------------------
    wire [6:0]  w_Opcode  = i_Instruction[6:0];
    wire [2:0]  w_Funct_3 = i_Instruction[14:12];
    wire [6:0]  w_Funct_7 = i_Instruction[31:25];

    // -------------------------------------------------------------------------
    // Decodificação do tipo de instrução
    // -------------------------------------------------------------------------
    wire w_Is_Lui     = (w_Opcode == `c_OP_LUI);
    wire w_Is_Auipc   = (w_Opcode == `c_OP_AUIPC);
    wire w_Is_Jal     = (w_Opcode == `c_OP_JAL);
    wire w_Is_Jalr    = (w_Opcode == `c_OP_JALR)   && (w_Funct_3 == `c_F3_JALR);
    wire w_Is_Branch  = (w_Opcode == `c_OP_BRANCH) && (w_Funct_3 != 3'b010) && (w_Funct_3 != 3'b011);
    wire w_Is_Load    = (w_Opcode == `c_OP_LOAD)   &&
                        ((w_Funct_3 == `c_F3_LB)  || (w_Funct_3 == `c_F3_LH) || (w_Funct_3 == `c_F3_LW) ||
                         (w_Funct_3 == `c_F3_LBU) || (w_Funct_3 == `c_F3_LHU));
    wire w_Is_Store   = (w_Opcode == `c_OP_STORE)  &&
                        ((w_Funct_3 == `c_F3_SB) || (w_Funct_3 == `c_F3_SH) || (w_Funct_3 == `c_F3_SW));

    // ALU com imediato: shifts exigem funct7 válido (SLLI = 0x00; SRLI/SRAI = 0x00/0x20)
    wire w_Is_Alu_Imm = (w_Opcode == `c_OP_IMM) &&
                        ((w_Funct_3 == `c_F3_SLL)     ? (w_Funct_7 == `c_F7_BASE) :
                         (w_Funct_3 == `c_F3_SRL_SRA) ? ((w_Funct_7 == `c_F7_BASE) || (w_Funct_7 == `c_F7_ALT)) :
                                                        1'b1);

    // Tipo R: o funct7 COMPLETO separa base, SUB/SRA, Zmmul e Xicrc
    wire w_Is_Op_Reg  = (w_Opcode == `c_OP_REG);
    wire w_Is_Alu_Reg = w_Is_Op_Reg &&
                        ((w_Funct_7 == `c_F7_BASE) ||
                         ((w_Funct_7 == `c_F7_ALT) && ((w_Funct_3 == `c_F3_ADD_SUB) || (w_Funct_3 == `c_F3_SRL_SRA))));
    wire w_Is_Mult    = w_Is_Op_Reg && (w_Funct_7 == `c_F7_MULDIV) && (w_Funct_3[2] == 1'b0);  // f3 = 000..011
    wire w_Is_Crc     = w_Is_Op_Reg && (w_Funct_7 == `c_F7_CRC) &&
                        ((w_Funct_3 == `c_F3_CRCB) || (w_Funct_3 == `c_F3_CRCH) || (w_Funct_3 == `c_F3_CRCW));

    // FENCE / ECALL / EBREAK e inválidas: NOP (não precisam de sinal próprio)

    // Instruções que escrevem em rd
    wire w_Writes_Rd  = w_Is_Lui | w_Is_Auipc | w_Is_Jal | w_Is_Jalr | w_Is_Load |
                        w_Is_Alu_Imm | w_Is_Alu_Reg | w_Is_Mult | w_Is_Crc;

    // -------------------------------------------------------------------------
    // FSM
    // -------------------------------------------------------------------------
    reg [`c_STATE_W-1:0] r_State, r_Next_State;

    always @(posedge i_Clk) begin
        if (i_Rst) r_State <= `c_ST_FETCH;
        else       r_State <= r_Next_State;
    end

    always @(*) begin
        case (r_State)
            `c_ST_FETCH:  r_Next_State = `c_ST_DECODE;
            `c_ST_DECODE: r_Next_State = `c_ST_EXEC;
            `c_ST_EXEC:   r_Next_State = (w_Is_Branch | w_Is_Store) ? `c_ST_FETCH : `c_ST_WB;
            `c_ST_WB:     r_Next_State = `c_ST_FETCH;
            default:      r_Next_State = `c_ST_FETCH;
        endcase
    end

    wire w_St_Fetch  = (r_State == `c_ST_FETCH);
    wire w_St_Decode = (r_State == `c_ST_DECODE);
    wire w_St_Exec   = (r_State == `c_ST_EXEC);
    wire w_St_WB     = (r_State == `c_ST_WB);

    assign o_State = r_State;

    // -------------------------------------------------------------------------
    // Barramento de memória
    // -------------------------------------------------------------------------
    // PC no FETCH/DECODE (busca); ULA no EXEC/WB (load/store e alinhamento na LSU)
    assign o_Address_Sel      = (w_St_Fetch | w_St_Decode) ? `c_ADDR_SEL_PC : `c_ADDR_SEL_ALU;

    // Leitura só quando é necessária: busca da instrução e load.
    // Com oe = 0 as memórias mantêm a saída registrada (IR e WB leem o valor certo).
    assign o_Output_Enable    = w_St_Fetch | (w_St_Exec & w_Is_Load);

    // Escrita na DMEM na borda do fim do EXEC
    assign o_Mem_Write_Enable = w_St_Exec & w_Is_Store;

    // Tamanho do acesso = funct3 (LB/LH/LW/LBU/LHU, SB/SH/SW)
    assign o_Op_Size          = w_Funct_3;

    // -------------------------------------------------------------------------
    // REGISTER_UNIT
    // -------------------------------------------------------------------------
    // IMEM síncrona: a instrução só está em data_o no DECODE
    assign o_IR_Write_Enable  = w_St_Decode;

    // PC é atualizado no último estado da instrução
    assign o_PC_Write         = (w_St_Exec & (w_Is_Branch | w_Is_Store)) |
                                (w_St_WB   & ~(w_Is_Branch | w_Is_Store));

    assign o_PC_Sel           = (w_Is_Jal | w_Is_Jalr | (w_Is_Branch & i_Taken)) ? `c_PC_SEL_TARGET
                                                                                  : `c_PC_SEL_PLUS4;

    assign o_Reg_Write_Enable = w_St_WB & w_Writes_Rd;

    always @(*) begin
        if      (w_Is_Load)             o_Write_Back_Sel = `c_WRITE_BACK_MEMORY;
        else if (w_Is_Jal | w_Is_Jalr)  o_Write_Back_Sel = `c_WRITE_BACK_PC;
        else if (w_Is_Mult)             o_Write_Back_Sel = `c_WRITE_BACK_MULT;
        else if (w_Is_Crc)              o_Write_Back_Sel = `c_WRITE_BACK_CRC;
        else                            o_Write_Back_Sel = `c_WRITE_BACK_ALU;
    end

    // -------------------------------------------------------------------------
    // Seleção dos operandos da ULA
    // -------------------------------------------------------------------------
    assign o_Src_A_Sel = (w_Is_Auipc | w_Is_Jal | w_Is_Branch) ? `c_SRC_A_PC  : `c_SRC_A_RS1;
    assign o_Src_B_Sel = (w_Is_Op_Reg)                         ? `c_SRC_B_RS2 : `c_SRC_B_IMM;

    // -------------------------------------------------------------------------
    // Operação da ULA
    // -------------------------------------------------------------------------
    // Operação aritmética/lógica comum a tipo R e tipo I.
    // i_Alt = funct7[5]: só vale para SUB (tipo R) e SRA/SRAI.
    function [`c_ALU_SEL_W-1:0] f_Alu_Op;
        input [2:0] i_F3;
        input       i_Sub;     // 1 = SUB (apenas tipo R)
        input       i_Sra;     // 1 = SRA/SRAI
        begin
            case (i_F3)
                `c_F3_ADD_SUB: f_Alu_Op = i_Sub ? `c_ALU_SUB : `c_ALU_ADD;
                `c_F3_SLL:     f_Alu_Op = `c_ALU_SLL;
                `c_F3_SLT:     f_Alu_Op = `c_ALU_SLT;
                `c_F3_SLTU:    f_Alu_Op = `c_ALU_SLTU;
                `c_F3_XOR:     f_Alu_Op = `c_ALU_XOR;
                `c_F3_SRL_SRA: f_Alu_Op = i_Sra ? `c_ALU_SRA : `c_ALU_SRL;
                `c_F3_OR:      f_Alu_Op = `c_ALU_OR;
                `c_F3_AND:     f_Alu_Op = `c_ALU_AND;
                default:       f_Alu_Op = `c_ALU_ADD;
            endcase
        end
    endfunction

    wire w_F7_Alt = (w_Funct_7 == `c_F7_ALT);

    always @(*) begin
        if (w_Is_Alu_Reg)
            o_ALU_Sel = f_Alu_Op(w_Funct_3, w_F7_Alt, w_F7_Alt);
        else if (w_Is_Alu_Imm)
            // ATENÇÃO: ADDI/XORI/ORI/ANDI NUNCA viram SUB, mesmo com imm[10] = 1
            o_ALU_Sel = f_Alu_Op(w_Funct_3, 1'b0, w_F7_Alt);
        else if (w_Is_Lui)
            o_ALU_Sel = `c_ALU_PASS_B;
        else
            // AUIPC, JAL, JALR, branch (alvo), load/store (endereço)
            o_ALU_Sel = `c_ALU_ADD;
    end

    // -------------------------------------------------------------------------
    // Operação do MULT e do CRC (funct3 -> código das Tabelas 10 e 11)
    // -------------------------------------------------------------------------
    always @(*) begin
        case (w_Funct_3)
            `c_F3_MUL:    o_Mult_Sel = `c_MULT_MUL;
            `c_F3_MULH:   o_Mult_Sel = `c_MULT_MULH;
            `c_F3_MULHSU: o_Mult_Sel = `c_MULT_MULHSU;
            `c_F3_MULHU:  o_Mult_Sel = `c_MULT_MULHU;
            default:      o_Mult_Sel = `c_MULT_MUL;
        endcase
    end

    always @(*) begin
        case (w_Funct_3)
            `c_F3_CRCB: o_CRC_Sel = `c_CRC_CRCB;
            `c_F3_CRCH: o_CRC_Sel = `c_CRC_CRCH;
            `c_F3_CRCW: o_CRC_Sel = `c_CRC_CRCW;
            default:    o_CRC_Sel = `c_CRC_CRCB;
        endcase
    end

endmodule
