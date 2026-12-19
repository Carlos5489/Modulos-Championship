/*
 * rvbl2_defines.vh
 * Definições comuns do microcontrolador ChipInventor RVBL-2
 * (núcleo RISC-V RV32I_Zmmul_Xicrc, multi-ciclo, FSM de 4 estados)
 *
 * Fonte única de constantes para todos os módulos: opcodes, funct3/funct7,
 * seletores dos muxes, códigos de operação de ULA/MULT/CRC, estados da FSM,
 * mapa de memória e valores de reset.
 *
 * Uso:  `include "rvbl2_defines.vh"   (com -I rtl/include no simulador/OpenLane)
 */

`ifndef RVBL2_DEFINES_VH
`define RVBL2_DEFINES_VH

// =============================================================================
// 1. Larguras básicas
// =============================================================================
`define c_XLEN               32          // largura dos dados / registradores
`define c_REG_ADDR_W         5           // 32 registradores -> 5 bits

// =============================================================================
// 2. Mapa de memória (Tabela 13 do Block Guide)
// =============================================================================
// IMEM: ROM de até 4 MB  ->  0x0040_0000 .. 0x007F_FFFF
`define c_IMEM_BASE          32'h0040_0000
`define c_IMEM_ADDR_BITS     22                  // 4 MB = 2^22 bytes
`define c_IMEM_TAG           10'h001             // address[31:22] == 10'h001

// DMEM: SRAM de 8 kB    ->  0x1001_0000 .. 0x1001_1FFF
`define c_DMEM_BASE          32'h1001_0000
`define c_DMEM_ADDR_BITS     13                  // 8 kB = 2^13 bytes
`define c_DMEM_TAG           19'h08008           // address[31:13] == 19'h08008
`define c_DMEM_WORDS         2048                // 8 kB / 4 bytes
`define c_DMEM_WORD_ADDR_W   11                  // log2(2048)

// =============================================================================
// 3. Valores de reset
// =============================================================================
`define c_PC_INITIAL_VALUE   32'h0040_0000       // início da IMEM
`define c_IR_NOP             32'h0000_0013       // addi x0, x0, 0
`define c_SP_INDEX           5'd2                // x2 = sp
`define c_GP_INDEX           5'd3                // x3 = gp
`define c_SP_INITIAL_VALUE   32'h1001_1FFC       // topo da DMEM (alinhado em 4)
`define c_GP_INITIAL_VALUE   32'h1001_0800       // gp no padrão RARS (DMEM + 0x800)

// =============================================================================
// 4. Opcodes RV32I + extensões (bits [6:0] da instrução)
// =============================================================================
`define c_OP_LUI             7'b0110111          // U
`define c_OP_AUIPC           7'b0010111          // U
`define c_OP_JAL             7'b1101111          // J
`define c_OP_JALR            7'b1100111          // I
`define c_OP_BRANCH          7'b1100011          // B
`define c_OP_LOAD            7'b0000011          // I
`define c_OP_STORE           7'b0100011          // S
`define c_OP_IMM             7'b0010011          // I  (ADDI, SLTI, ..., SRAI)
`define c_OP_REG             7'b0110011          // R  (base, Zmmul e Xicrc)
`define c_OP_FENCE           7'b0001111          // I  (tratado como NOP)
`define c_OP_SYSTEM          7'b1110011          // I  (ECALL / EBREAK)

// =============================================================================
// 5. funct7 (bits [31:25]) para instruções com opcode c_OP_REG
// =============================================================================
`define c_F7_BASE            7'b0000000          // ADD, SLL, SLT, ..., SRL, OR, AND
`define c_F7_ALT             7'b0100000          // SUB, SRA (e SRAI em OP_IMM)
`define c_F7_MULDIV          7'b0000001          // Zmmul: MUL, MULH, MULHSU, MULHU
`define c_F7_CRC             7'b1000000          // Xicrc: CRCB, CRCH, CRCW

// =============================================================================
// 6. funct3 (bits [14:12])
// =============================================================================
// 6.1 Aritméticas / lógicas (OP_REG e OP_IMM)
`define c_F3_ADD_SUB         3'b000              // ADD/SUB/ADDI
`define c_F3_SLL             3'b001              // SLL/SLLI
`define c_F3_SLT             3'b010              // SLT/SLTI
`define c_F3_SLTU            3'b011              // SLTU/SLTIU
`define c_F3_XOR             3'b100              // XOR/XORI
`define c_F3_SRL_SRA         3'b101              // SRL/SRA/SRLI/SRAI
`define c_F3_OR              3'b110              // OR/ORI
`define c_F3_AND             3'b111              // AND/ANDI

// 6.2 Branches (OP_BRANCH)
`define c_F3_BEQ             3'b000
`define c_F3_BNE             3'b001
`define c_F3_BLT             3'b100
`define c_F3_BGE             3'b101
`define c_F3_BLTU            3'b110
`define c_F3_BGEU            3'b111

// 6.3 Loads / stores (OP_LOAD / OP_STORE) -> também é o op_size da LSU
`define c_F3_LB              3'b000
`define c_F3_LH              3'b001
`define c_F3_LW              3'b010
`define c_F3_LBU             3'b100
`define c_F3_LHU             3'b101
`define c_F3_SB              3'b000
`define c_F3_SH              3'b001
`define c_F3_SW              3'b010

// 6.4 Zmmul (OP_REG + c_F7_MULDIV)
`define c_F3_MUL             3'b000
`define c_F3_MULH            3'b001
`define c_F3_MULHSU          3'b010
`define c_F3_MULHU           3'b011

// 6.5 Xicrc (OP_REG + c_F7_CRC)
`define c_F3_CRCB            3'b000
`define c_F3_CRCH            3'b001
`define c_F3_CRCW            3'b010

// 6.6 JALR / SYSTEM / FENCE
`define c_F3_JALR            3'b000
`define c_F3_PRIV            3'b000              // ECALL/EBREAK
`define c_F3_FENCE           3'b000

// 6.7 imm[11:0] das instruções SYSTEM
`define c_IMM_ECALL          12'h000
`define c_IMM_EBREAK         12'h001

// =============================================================================
// 7. Seleção de operação da ULA (Tabela 9) - i_ALU_Sel [3:0]
// =============================================================================
`define c_ALU_SEL_W          4
`define c_ALU_PASS_B         4'h0                // Q = B         (LUI)
`define c_ALU_ADD            4'h1                // Q = A + B
`define c_ALU_SUB            4'h2                // Q = A - B
`define c_ALU_AND            4'h3                // Q = A & B
`define c_ALU_OR             4'h4                // Q = A | B
`define c_ALU_XOR            4'h5                // Q = A ^ B
`define c_ALU_SLL            4'h6                // Q = A << B[4:0]
`define c_ALU_SRL            4'h7                // Q = A >> B[4:0]
`define c_ALU_SRA            4'h8                // Q = A >>> B[4:0]
`define c_ALU_SLT            4'h9                // Q = (A < B) com sinal
`define c_ALU_SLTU           4'hA                // Q = (A < B) sem sinal

// =============================================================================
// 8. Seleção do multiplicador (Tabela 10) - i_Mult_Sel [3:0]
// =============================================================================
`define c_MULT_SEL_W         4
`define c_MULT_MUL           4'h0                // (s x s)[31:0]
`define c_MULT_MULH          4'h1                // (s x s)[63:32]
`define c_MULT_MULHSU        4'h2                // (s x u)[63:32]
`define c_MULT_MULHU         4'h3                // (u x u)[63:32]

// =============================================================================
// 9. Seleção do CRC (Tabela 11) - i_CRC_Sel [3:0]
// =============================================================================
`define c_CRC_SEL_W          4
`define c_CRC_CRCB           4'h0                // CRC-16 sobre 8 bits de rs1
`define c_CRC_CRCH           4'h1                // CRC-16 sobre 16 bits de rs1
`define c_CRC_CRCW           4'h2                // CRC-16 sobre 32 bits de rs1
`define c_CRC_POLY           16'h1021            // CRC-16/CCITT (validado pelo firmware)

// =============================================================================
// 10. Seletores de mux do datapath (gerados pela Unidade de Controle)
// =============================================================================
// 10.1 Write back (REGISTER_UNIT) - i_Write_Back_Sel [2:0]
`define c_WB_SEL_W           3
`define c_WRITE_BACK_ALU     3'b000              // resultado da ULA
`define c_WRITE_BACK_PC      3'b001              // PC + 4 (JAL / JALR)
`define c_WRITE_BACK_MEMORY  3'b010              // dado do load (LSU)
`define c_WRITE_BACK_MULT    3'b011              // resultado do MULT
`define c_WRITE_BACK_CRC     3'b100              // resultado do CRC

// 10.2 Entrada A da ULA
`define c_SRC_A_RS1          1'b0
`define c_SRC_A_PC           1'b1                // AUIPC, JAL, branch (alvo)

// 10.3 Entrada B da ULA
`define c_SRC_B_RS2          1'b0
`define c_SRC_B_IMM          1'b1

// 10.4 Próximo PC (REGISTER_UNIT) - i_PC_Sel
`define c_PC_SEL_PLUS4       1'b0                // PC + 4
`define c_PC_SEL_TARGET      1'b1                // alvo calculado pela ULA

// 10.5 Endereço enviado à LSU / barramento
`define c_ADDR_SEL_PC        1'b0                // FETCH e DECODE
`define c_ADDR_SEL_ALU       1'b1                // EXEC e WB (load/store)

// 10.6 Mux de leitura data_o (ADDR_DECODER.o_Mux_Sel)
`define c_DATA_SEL_IMEM      1'b0
`define c_DATA_SEL_DMEM      1'b1

// =============================================================================
// 11. Estados da FSM da Unidade de Controle
// =============================================================================
`define c_STATE_W            2
`define c_ST_FETCH           2'd0                // endereço = PC, oe = 1
`define c_ST_DECODE          2'd1                // latência da IMEM; IR <- data_o
`define c_ST_EXEC            2'd2                // ULA/MULT/CRC; load/store no barramento
`define c_ST_WB              2'd3                // escrita em rd; PC <- próximo PC

`endif // RVBL2_DEFINES_VH