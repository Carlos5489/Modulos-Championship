/*
    Data Memory
*/

module DMEM (
    input i_Clk,
    input i_Rst,
    input [31:0] i_Data,
    input [31:0] i_Address,
    input i_Write_Enable,         // o_dmem_we
    input i_oe,                   // o_dmem_oe
    input [3:0] i_Byte_Write,     // o_bw (máscara da LSU)

    output reg [31:0] o_Data
);  
    /* 8KB SRAM: 2048 palavras de 32 bits */
    reg [31:0] r_Contents [0:2047];

    wire [10:0] w_Word_Addr = i_Address[12:2]; // word index
    
    // Synchronous Write 
    always @(posedge i_Clk) begin
        // Synchronous Write, por byte
        if (i_Write_Enable) begin
            if (i_Byte_Write[0]) r_Contents[w_Word_Addr][7:0]   <= i_Data[7:0];
            if (i_Byte_Write[1]) r_Contents[w_Word_Addr][15:8]  <= i_Data[15:8];
            if (i_Byte_Write[2]) r_Contents[w_Word_Addr][23:16] <= i_Data[23:16];
            if (i_Byte_Write[3]) r_Contents[w_Word_Addr][31:24] <= i_Data[31:24];
        end
    end

    /* Leitura síncrona: só a saída registrada é resetada */
    always @(posedge i_Clk) begin
        if (i_Rst) o_Data <= 32'h0;
        else if (i_oe) o_Data <= r_Contents[w_Word_Addr];
    end
endmodule