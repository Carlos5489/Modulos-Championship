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
    output        o_Address_Sel,               // 0 = PC / 1 = ALU
    output        o_Output_Enable,             // oe para o ADDR_DECODER
    output        o_Mem_Write_Enable,          // we para o ADDR_DECODER (store)
    output [2:0]  o_Op_Size,                   // funct3 -> LSU

    // REGISTER_UNIT
    output        o_IR_Write_Enable,
    output        o_PC_Write,
    output        o_PC_Sel,                    // 0 = PC+4 / 1 = TARGET
    output        o_Reg_Write_Enable,
    output reg [2:0] o_Write_Back_Sel,

    // Datapath
    output        o_Src_A_Sel,                 // 0 = RS1 / 1 = PC
    output        o_Src_B_Sel,                 // 0 = RS2 / 1 = IMM
    output reg [3:0] o_ALU_Sel,
    output reg [3:0] o_Mult_Sel,
    output reg [3:0] o_CRC_Sel,

    // Depuração / testbench
    output [1:0]  o_State
);

    // -------------------------------------------------------------------------
    // Constantes locais
    // -------------------------------------------------------------------------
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

    // Write Back
    localparam [2:0] c_WRITE_BACK_ALU    = 3'b000;
    localparam [2:0] c_WRITE_BACK_PC     = 3'b001;
    localparam [2:0] c_WRITE_BACK_MEMORY = 3'b010;
    localparam [2:0] c_WRITE_BACK_MULT   = 3'b011;
    localparam [2:0] c_WRITE_BACK_CRC    = 3'b100;

    // Muxes
    localparam c_SRC_A_RS1     = 1'b0;
    localparam c_SRC_A_PC      = 1'b1;
    localparam c_SRC_B_RS2     = 1'b0;
    localparam c_SRC_B_IMM     = 1'b1;
    localparam c_PC_SEL_PLUS4  = 1'b0;
    localparam c_PC_SEL_TARGET = 1'b1;
    localparam c_ADDR_SEL_PC   = 1'b0;
    localparam c_ADDR_SEL_ALU  = 1'b1;

    // Estados FSM
    localparam [1:0] c_ST_FETCH  = 2'd0;
    localparam [1:0] c_ST_DECODE = 2'd1;
    localparam [1:0] c_ST_EXEC   = 2'd2;
    localparam [1:0] c_ST_WB     = 2'd3;

    // -------------------------------------------------------------------------
    // Campos da instrução
    // -------------------------------------------------------------------------
    wire [6:0] w_Opcode  = i_Instruction[6:0];
    wire [2:0] w_Funct_3 = i_Instruction[14:12];
    wire [6:0] w_Funct_7 = i_Instruction[31:25];

    // -------------------------------------------------------------------------
    // Decodificação do tipo de instrução
    // -------------------------------------------------------------------------
    wire w_Is_Lui     = (w_Opcode == c_OP_LUI);
    wire w_Is_Auipc   = (w_Opcode == c_OP_AUIPC);
    wire w_Is_Jal     = (w_Opcode == c_OP_JAL);
    wire w_Is_Jalr    = (w_Opcode == c_OP_JALR)   && (w_Funct_3 == c_F3_JALR);
    wire w_Is_Branch  = (w_Opcode == c_OP_BRANCH) && (w_Funct_3 != 3'b010) && (w_Funct_3 != 3'b011);
    wire w_Is_Load    = (w_Opcode == c_OP_LOAD)   &&
                        ((w_Funct_3 == c_F3_LB)  || (w_Funct_3 == c_F3_LH) || (w_Funct_3 == c_F3_LW) ||
                         (w_Funct_3 == c_F3_LBU) || (w_Funct_3 == c_F3_LHU));
    wire w_Is_Store   = (w_Opcode == c_OP_STORE)  &&
                        ((w_Funct_3 == c_F3_SB) || (w_Funct_3 == c_F3_SH) || (w_Funct_3 == c_F3_SW));

    wire w_Is_Alu_Imm = (w_Opcode == c_OP_IMM) &&
                        ((w_Funct_3 == c_F3_SLL)     ? (w_Funct_7 == c_F7_BASE) :
                         (w_Funct_3 == c_F3_SRL_SRA) ? ((w_Funct_7 == c_F7_BASE) || (w_Funct_7 == c_F7_ALT)) :
                                                       1'b1);

    wire w_Is_Op_Reg  = (w_Opcode == c_OP_REG);
    wire w_Is_Alu_Reg = w_Is_Op_Reg &&
                        ((w_Funct_7 == c_F7_BASE) ||
                         ((w_Funct_7 == c_F7_ALT) && ((w_Funct_3 == c_F3_ADD_SUB) || (w_Funct_3 == c_F3_SRL_SRA))));
    wire w_Is_Mult    = w_Is_Op_Reg && (w_Funct_7 == c_F7_MULDIV) && (w_Funct_3[2] == 1'b0);
    wire w_Is_Crc     = w_Is_Op_Reg && (w_Funct_7 == c_F7_CRC) &&
                        ((w_Funct_3 == c_F3_CRCB) || (w_Funct_3 == c_F3_CRCH) || (w_Funct_3 == c_F3_CRCW));

    wire w_Writes_Rd  = w_Is_Lui | w_Is_Auipc | w_Is_Jal | w_Is_Jalr | w_Is_Load |
                        w_Is_Alu_Imm | w_Is_Alu_Reg | w_Is_Mult | w_Is_Crc;

    // -------------------------------------------------------------------------
    // FSM
    // -------------------------------------------------------------------------
    reg [1:0] r_State, r_Next_State;

    always @(posedge i_Clk) begin
        if (i_Rst) r_State <= c_ST_FETCH;
        else       r_State <= r_Next_State;
    end

    always @(*) begin
        case (r_State)
            c_ST_FETCH:  r_Next_State = c_ST_DECODE;
            c_ST_DECODE: r_Next_State = c_ST_EXEC;
            c_ST_EXEC:   r_Next_State = (w_Is_Branch | w_Is_Store) ? c_ST_FETCH : c_ST_WB;
            c_ST_WB:     r_Next_State = c_ST_FETCH;
            default:     r_Next_State = c_ST_FETCH;
        endcase
    end

    wire w_St_Fetch  = (r_State == c_ST_FETCH);
    wire w_St_Decode = (r_State == c_ST_DECODE);
    wire w_St_Exec   = (r_State == c_ST_EXEC);
    wire w_St_WB     = (r_State == c_ST_WB);

    assign o_State = r_State;

    // -------------------------------------------------------------------------
    // Barramento de memória
    // -------------------------------------------------------------------------
    assign o_Address_Sel      = (w_St_Fetch | w_St_Decode) ? c_ADDR_SEL_PC : c_ADDR_SEL_ALU;
    assign o_Output_Enable    = w_St_Fetch | (w_St_Exec & w_Is_Load);
    assign o_Mem_Write_Enable = w_St_Exec & w_Is_Store;
    assign o_Op_Size          = w_Funct_3;

    // -------------------------------------------------------------------------
    // REGISTER_UNIT
    // -------------------------------------------------------------------------
    assign o_IR_Write_Enable  = w_St_Decode;
    assign o_PC_Write         = (w_St_Exec & (w_Is_Branch | w_Is_Store)) |
                                (w_St_WB   & ~(w_Is_Branch | w_Is_Store));
    assign o_PC_Sel           = (w_Is_Jal | w_Is_Jalr | (w_Is_Branch & i_Taken)) ? c_PC_SEL_TARGET
                                                                                 : c_PC_SEL_PLUS4;
    assign o_Reg_Write_Enable = w_St_WB & w_Writes_Rd;

    always @(*) begin
        if      (w_Is_Load)            o_Write_Back_Sel = c_WRITE_BACK_MEMORY;
        else if (w_Is_Jal | w_Is_Jalr) o_Write_Back_Sel = c_WRITE_BACK_PC;
        else if (w_Is_Mult)            o_Write_Back_Sel = c_WRITE_BACK_MULT;
        else if (w_Is_Crc)             o_Write_Back_Sel = c_WRITE_BACK_CRC;
        else                           o_Write_Back_Sel = c_WRITE_BACK_ALU;
    end

    // -------------------------------------------------------------------------
    // Seleção dos operandos da ULA
    // -------------------------------------------------------------------------
    assign o_Src_A_Sel = (w_Is_Auipc | w_Is_Jal | w_Is_Branch) ? c_SRC_A_PC  : c_SRC_A_RS1;
    assign o_Src_B_Sel = (w_Is_Op_Reg)                         ? c_SRC_B_RS2 : c_SRC_B_IMM;

    // -------------------------------------------------------------------------
    // Operação da ULA (substituída a function por always @(*))
    // -------------------------------------------------------------------------
    wire w_F7_Alt = (w_Funct_7 == c_F7_ALT);

    always @(*) begin
        if (w_Is_Alu_Reg) begin
            case (w_Funct_3)
                c_F3_ADD_SUB: o_ALU_Sel = w_F7_Alt ? c_ALU_SUB : c_ALU_ADD;
                c_F3_SLL:     o_ALU_Sel = c_ALU_SLL;
                c_F3_SLT:     o_ALU_Sel = c_ALU_SLT;
                c_F3_SLTU:    o_ALU_Sel = c_ALU_SLTU;
                c_F3_XOR:     o_ALU_Sel = c_ALU_XOR;
                c_F3_SRL_SRA: o_ALU_Sel = w_F7_Alt ? c_ALU_SRA : c_ALU_SRL;
                c_F3_OR:      o_ALU_Sel = c_ALU_OR;
                c_F3_AND:     o_ALU_Sel = c_ALU_AND;
                default:      o_ALU_Sel = c_ALU_ADD;
            endcase
        end
        else if (w_Is_Alu_Imm) begin
            // ADDI/XORI/ORI/ANDI NUNCA viram SUB, mesmo com imm[10] = 1
            case (w_Funct_3)
                c_F3_ADD_SUB: o_ALU_Sel = c_ALU_ADD;
                c_F3_SLL:     o_ALU_Sel = c_ALU_SLL;
                c_F3_SLT:     o_ALU_Sel = c_ALU_SLT;
                c_F3_SLTU:    o_ALU_Sel = c_ALU_SLTU;
                c_F3_XOR:     o_ALU_Sel = c_ALU_XOR;
                c_F3_SRL_SRA: o_ALU_Sel = w_F7_Alt ? c_ALU_SRA : c_ALU_SRL;
                c_F3_OR:      o_ALU_Sel = c_ALU_OR;
                c_F3_AND:     o_ALU_Sel = c_ALU_AND;
                default:      o_ALU_Sel = c_ALU_ADD;
            endcase
        end
        else if (w_Is_Lui) begin
            o_ALU_Sel = c_ALU_PASS_B;
        end
        else begin
            // AUIPC, JAL, JALR, branch (alvo), load/store (endereço)
            o_ALU_Sel = c_ALU_ADD;
        end
    end

    // -------------------------------------------------------------------------
    // Operação do MULT e do CRC
    // -------------------------------------------------------------------------
    always @(*) begin
        case (w_Funct_3)
            c_F3_MUL:    o_Mult_Sel = c_MULT_MUL;
            c_F3_MULH:   o_Mult_Sel = c_MULT_MULH;
            c_F3_MULHSU: o_Mult_Sel = c_MULT_MULHSU;
            c_F3_MULHU:  o_Mult_Sel = c_MULT_MULHU;
            default:     o_Mult_Sel = c_MULT_MUL;
        endcase
    end

    always @(*) begin
        case (w_Funct_3)
            c_F3_CRCB: o_CRC_Sel = c_CRC_CRCB;
            c_F3_CRCH: o_CRC_Sel = c_CRC_CRCH;
            c_F3_CRCW: o_CRC_Sel = c_CRC_CRCW;
            default:   o_CRC_Sel = c_CRC_CRCB;
        endcase
    end

endmodule