`include "rvbl2_defines.vh"

/*
 * RISCV_CORE
 * Núcleo RISC-V multi-ciclo do ChipInventor RVBL-2 (RV32I_Zmmul_Xicrc)
 *
 * Integra:
 *   CONTROL_UNIT    - FSM (FETCH, DECODE, EXEC, WB) e sinais de controle
 *   REGISTER_UNIT   - IR, PC, banco de registradores e mux de write back
 *   IMM_EXT_RV32    - gerador de imediatos
 *   ULA_RV32        - unidade lógica e aritmética
 *   MULT            - multiplicador (Zmmul)
 *   CRC_RV32        - CRC-16 (Xicrc)
 *   BRANCH_CMP_RV32 - comparador de branch
 *   LSU             - interface com o barramento de memória
 *
 * Muxes internos:
 *   srcA     : rs1 ou PC        (o_Src_A_Sel)
 *   srcB     : rs2 ou imediato  (o_Src_B_Sel)
 *   endereço : PC ou ULA        (o_Address_Sel)
 *
 * Interface externa (ligada ao ADDR_DECODER e ao mux data_o no top do IP):
 *   o_Address       endereço alinhado em palavra (bits [1:0] = 0)
 *   o_Write_Data    dado de escrita já posicionado na palavra (store)
 *   o_Byte_Write    máscara de bytes do store
 *   o_Write_Enable  escrita (store, estado EXEC)
 *   o_Output_Enable leitura (FETCH e EXEC de load)
 *   i_Data          palavra lida (data_o): instrução ou dado
 */

module RISCV_CORE (
    input         i_Clk,
    input         i_Rst,

    input  [31:0] i_Data,            // data_o do barramento (IMEM ou DMEM)

    output [31:0] o_Address,         // para o ADDR_DECODER
    output [31:0] o_Write_Data,      // para a DMEM
    output [3:0]  o_Byte_Write,      // para o ADDR_DECODER
    output        o_Write_Enable,    // para o ADDR_DECODER
    output        o_Output_Enable    // para o ADDR_DECODER
);

    // -------------------------------------------------------------------------
    // Fios internos
    // -------------------------------------------------------------------------
    // REGISTER_UNIT
    wire [31:0] w_IR;
    wire [31:0] w_PC;
    wire [31:0] w_Rs_1;
    wire [31:0] w_Rs_2;

    // Datapath
    wire [31:0] w_Immediate;
    wire [31:0] w_ALU_A;
    wire [31:0] w_ALU_B;
    wire [31:0] w_ALU_Result;
    wire [31:0] w_Mult_Result;
    wire [31:0] w_CRC_Result;
    wire        w_Taken;

    // LSU
    wire [31:0] w_Core_Address;      // endereço com os 2 bits inferiores (byte)
    wire [31:0] w_Load_Data;         // dado do load alinhado e estendido

    // Sinais de controle
    wire                      w_Address_Sel;
    wire [2:0]                w_Op_Size;
    wire                      w_IR_Write;
    wire                      w_PC_Write;
    wire                      w_PC_Sel;
    wire                      w_Reg_Write;
    wire [`c_WB_SEL_W-1:0]    w_Write_Back_Sel;
    wire                      w_Src_A_Sel;
    wire                      w_Src_B_Sel;
    wire [`c_ALU_SEL_W-1:0]   w_ALU_Sel;
    wire [`c_MULT_SEL_W-1:0]  w_Mult_Sel;
    wire [`c_CRC_SEL_W-1:0]   w_CRC_Sel;
    wire [`c_STATE_W-1:0]     w_State;   // depuração (observável no testbench)

    // -------------------------------------------------------------------------
    // Unidade de Controle
    // -------------------------------------------------------------------------
    CONTROL_UNIT u_Control_Unit (
        .i_Instruction      (w_IR),
        .i_Taken            (w_Taken),
        .i_Clk              (i_Clk),
        .i_Rst              (i_Rst),

        .o_Address_Sel      (w_Address_Sel),
        .o_Output_Enable    (o_Output_Enable),
        .o_Mem_Write_Enable (o_Write_Enable),
        .o_Op_Size          (w_Op_Size),

        .o_IR_Write_Enable  (w_IR_Write),
        .o_PC_Write         (w_PC_Write),
        .o_PC_Sel           (w_PC_Sel),
        .o_Reg_Write_Enable (w_Reg_Write),
        .o_Write_Back_Sel   (w_Write_Back_Sel),

        .o_Src_A_Sel        (w_Src_A_Sel),
        .o_Src_B_Sel        (w_Src_B_Sel),
        .o_ALU_Sel          (w_ALU_Sel),
        .o_Mult_Sel         (w_Mult_Sel),
        .o_CRC_Sel          (w_CRC_Sel),

        .o_State            (w_State)
    );

    // -------------------------------------------------------------------------
    // IR, PC e banco de registradores
    // -------------------------------------------------------------------------
    REGISTER_UNIT u_Register_Unit (
        .i_Memory_Data      (w_Load_Data),
        .i_ALU_Output       (w_ALU_Result),
        .i_Mult_Result      (w_Mult_Result),
        .i_CRC_Result       (w_CRC_Result),
        .i_Instruction      (i_Data),          // instrução vem direto de data_o
        .i_Write_Back_Sel   (w_Write_Back_Sel),
        .i_PC_Sel           (w_PC_Sel),
        .i_PC_Write         (w_PC_Write),
        .i_IR_Write         (w_IR_Write),
        .i_Write_Enable     (w_Reg_Write),
        .i_Clk              (i_Clk),
        .i_Rst              (i_Rst),

        .o_IR_Output        (w_IR),
        .o_PC_Output        (w_PC),
        .o_Data_Rs_1        (w_Rs_1),
        .o_Data_Rs_2        (w_Rs_2)
    );

    // -------------------------------------------------------------------------
    // Gerador de imediatos
    // -------------------------------------------------------------------------
    IMM_EXT_RV32 u_Imm_Ext (
        .i_Instruction      (w_IR),
        .o_Immediate        (w_Immediate)
    );

    // -------------------------------------------------------------------------
    // Muxes de entrada da ULA
    // -------------------------------------------------------------------------
    assign w_ALU_A = (w_Src_A_Sel == `c_SRC_A_PC)  ? w_PC        : w_Rs_1;
    assign w_ALU_B = (w_Src_B_Sel == `c_SRC_B_IMM) ? w_Immediate : w_Rs_2;

    // -------------------------------------------------------------------------
    // Unidades de execução
    // -------------------------------------------------------------------------
    ULA_RV32 u_ULA (
        .i_A                (w_ALU_A),
        .i_B                (w_ALU_B),
        .i_ALU_Sel          (w_ALU_Sel),
        .o_Q                (w_ALU_Result)
    );

    MULT u_Mult (
        .i_A                (w_Rs_1),
        .i_B                (w_Rs_2),
        .i_Mult_Sel         (w_Mult_Sel),
        .o_Result           (w_Mult_Result)
    );

    CRC_RV32 u_CRC (
        .i_A                (w_Rs_1),          // dado
        .i_B                (w_Rs_2),          // CRC acumulado
        .i_CRC_Sel          (w_CRC_Sel),
        .o_Result           (w_CRC_Result)
    );

    BRANCH_CMP_RV32 u_Branch_Cmp (
        .i_A                (w_Rs_1),
        .i_B                (w_Rs_2),
        .i_Funct3           (w_IR[14:12]),
        .o_Taken            (w_Taken)
    );

    // -------------------------------------------------------------------------
    // Mux de endereço: PC (FETCH/DECODE) ou ULA (EXEC/WB)
    // -------------------------------------------------------------------------
    assign w_Core_Address = (w_Address_Sel == `c_ADDR_SEL_ALU) ? w_ALU_Result : w_PC;

    // -------------------------------------------------------------------------
    // Load/Store Unit
    // -------------------------------------------------------------------------
    LSU u_LSU (
        .core_data_o        (w_Rs_2),          // dado a ser escrito (store)
        .core_address_o     (w_Core_Address),
        .mem_data_o         (i_Data),          // palavra lida da memória
        .mem_data_i         (o_Write_Data),    // dado posicionado para a DMEM
        .core_data_i        (w_Load_Data),     // dado alinhado para o banco
        .mem_address_i      (o_Address),       // endereço alinhado em palavra
        .op_size_o          (w_Op_Size),
        .byte_write_i       (o_Byte_Write)
    );

endmodule
