module ADDR_DECODER (
    input i_Clk,
    input i_Rst,
    input [31:0] i_Address,
    input i_Write_Enable,
    input i_oe,
    input [3:0] i_Byte_Write,

    output [31:0] o_Address,
    output o_DMEM_we,
    output o_DMEM_oe,   // oe para a DMEM
    output o_IMEM_oe,   // oe para a IMEM
    output [3:0] o_Byte_Write,
    output o_Mux_Sel          // 1 = DMEM, 0 = IMEM
);

    // DMEM: 0x10010000, 8KB (13 bits de offset)
    wire sel_IMEM = (i_Address[31:22] == 10'h001);     // 0x00400000 - 0x007FFFFF (4 MB)
    wire sel_DMEM = (i_Address[31:13] == 19'h08008);   // 0x10010000 - 0x10011FFF (8 kB)

    /* As duas memórias têm leitura síncrona: a seleção do mux acompanha o dado */
    reg r_Sel_DMEM_D;
    always @(posedge i_Clk) begin
        if (i_Rst) r_Sel_DMEM_D <= 1'b0;
        else r_Sel_DMEM_D <= sel_DMEM;
    end

    /* Roteamento */
    assign o_Address = {i_Address[31:2], 2'b00};  // ignora os 2 bits inferiores
    assign o_IMEM_oe = i_oe & sel_IMEM;
    assign o_DMEM_oe = i_oe & sel_DMEM;
    assign o_Mux_Sel = r_Sel_DMEM_D;
    assign o_DMEM_we = i_Write_Enable & sel_DMEM;
    assign o_Byte_Write = (sel_DMEM) ? i_Byte_Write : 4'b0000;
    
endmodule