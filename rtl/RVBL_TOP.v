`include "rvbl2_defines.vh"

/*
 * RVBL_TOP
 * Top do IP ChipInventor RVBL-2 (Block Guide, Figuras 1, 2 e 4)
 *
 *            +---------------------------------------------+
 *   clk_i -->|  RISCV_CORE <--> ADDR_DECODER --> IMEM (ROM) |--> tx_o
 *   rst_i -->|      ^               |       \--> DMEM (SRAM)|<-> pins_io[7:0]
 *    rx_i -->|      +---- data_o ---+-- mux <----+          |
 *            +---------------------------------------------+
 *
 * IMEM: firmware completo (IMEM.v) por padrão; com a macro RVBL2_IMEM_MOCK
 *       usa o programa reduzido do IMEM_MOCK.v (fluxo do OpenLane).
 *
 * Mapa de memória:
 *   IMEM  0x0040_0000 - 0x007F_FFFF
 *   DMEM  0x1001_0000 - 0x1001_1FFF
 *
 * Reset: ativo em nível alto (rst_i = 1 reinicia o IP).
 *
 * rx_i, tx_o e pins_io[7:0]: previstos na Figura 1, mas sem periférico
 * definido no mapa de memória desta fase. Ficam amarrados:
 *   tx_o    = 1 (nível de repouso de uma UART)
 *   pins_io = alta impedância (entrada)
 *   rx_i    = não utilizado
 */

module RVBL_TOP (
    input        clk_i,
    input        rst_i,
    input        rx_i,
    output       tx_o,
    inout  [7:0] pins_io
);

    // -------------------------------------------------------------------------
    // Barramento núcleo <-> decodificador
    // -------------------------------------------------------------------------
    wire [31:0] w_Core_Address;
    wire [31:0] w_Core_Write_Data;
    wire [3:0]  w_Core_Byte_Write;
    wire        w_Core_Write_Enable;
    wire        w_Core_Output_Enable;

    // Decodificador -> memórias
    wire [31:0] w_Mem_Address;
    wire        w_DMEM_we;
    wire        w_DMEM_oe;
    wire        w_IMEM_oe;
    wire [3:0]  w_DMEM_Byte_Write;
    wire        w_Data_Sel;

    // Memórias -> mux data_o -> núcleo
    wire [31:0] w_IMEM_Data;
    wire [31:0] w_DMEM_Data;
    wire [31:0] w_Data_O;

    // -------------------------------------------------------------------------
    // Núcleo RISC-V
    // -------------------------------------------------------------------------
    RISCV_CORE u_Core (
        .i_Clk           (clk_i),
        .i_Rst           (rst_i),
        .i_Data          (w_Data_O),
        .o_Address       (w_Core_Address),
        .o_Write_Data    (w_Core_Write_Data),
        .o_Byte_Write    (w_Core_Byte_Write),
        .o_Write_Enable  (w_Core_Write_Enable),
        .o_Output_Enable (w_Core_Output_Enable)
    );

    // -------------------------------------------------------------------------
    // Decodificador de endereços (MMIO)
    // -------------------------------------------------------------------------
    ADDR_DECODER u_Addr_Decoder (
        .i_Clk           (clk_i),
        .i_Rst           (rst_i),
        .i_Address       (w_Core_Address),
        .i_Write_Enable  (w_Core_Write_Enable),
        .i_oe            (w_Core_Output_Enable),
        .i_Byte_Write    (w_Core_Byte_Write),
        .o_Address       (w_Mem_Address),
        .o_DMEM_we       (w_DMEM_we),
        .o_DMEM_oe       (w_DMEM_oe),
        .o_IMEM_oe       (w_IMEM_oe),
        .o_Byte_Write    (w_DMEM_Byte_Write),
        .o_Mux_Sel       (w_Data_Sel)
    );

    // -------------------------------------------------------------------------
    // Memória de instruções (ROM, leitura síncrona)
    //   Simulação / validação : IMEM.v      (firmware oficial completo)
    //   OpenLane              : IMEM_MOCK.v (3 instruções), com a macro
    //                           RVBL2_IMEM_MOCK definida no config.json
    // O nome da instância (u_IMEM) é o mesmo nos dois casos.
    // -------------------------------------------------------------------------
`ifdef RVBL2_IMEM_MOCK
    IMEM_MOCK u_IMEM (
`else
    IMEM u_IMEM (
`endif
        .i_Clk           (clk_i),
        .i_Rst           (rst_i),
        .i_Address       (w_Mem_Address),
        .i_oe            (w_IMEM_oe),
        .o_Instruction   (w_IMEM_Data)
    );

    // -------------------------------------------------------------------------
    // Memória de dados (SRAM, leitura e escrita síncronas)
    // -------------------------------------------------------------------------
    DMEM u_DMEM (
        .i_Clk           (clk_i),
        .i_Rst           (rst_i),
        .i_Data          (w_Core_Write_Data),
        .i_Address       (w_Mem_Address),
        .i_Write_Enable  (w_DMEM_we),
        .i_oe            (w_DMEM_oe),
        .i_Byte_Write    (w_DMEM_Byte_Write),
        .o_Data          (w_DMEM_Data)
    );

    // -------------------------------------------------------------------------
    // Mux de leitura data_o (seleção registrada no ADDR_DECODER)
    // -------------------------------------------------------------------------
    assign w_Data_O = (w_Data_Sel == `c_DATA_SEL_DMEM) ? w_DMEM_Data : w_IMEM_Data;

    // -------------------------------------------------------------------------
    // Pinos sem periférico definido nesta fase
    // -------------------------------------------------------------------------
    assign tx_o    = 1'b1;      // UART em repouso
    assign pins_io = 8'bz;      // GPIO como entrada (alta impedância)

endmodule
