/* Registers Default Values */
`define c_SP_INDEX          2
`define c_GP_INDEX          3
`define c_SP_INITIAL_VALUE  32'h1001_1FFC  // Stack Pointer
`define c_GP_INITIAL_VALUE  32'h1001_0800  // Global Pointer
`define c_PC_INITIAL_VALUE  32'h0040_0000  // Program Counter
`define c_IR_NOP            32'h0000_0013  // NOP (addi x0, x0, 0)

/* Write-back Mux */
`define c_WRITE_BACK_ALU    2'b00
`define c_WRITE_BACK_PC     2'b01
`define c_WRITE_BACK_MEMORY 2'b10

module REGISTER_UNIT (
    input [31:0] i_Memory_Data,       // dado vindo do LSU
    input [31:0] i_ALU_Output,
    input [31:0] i_Instruction,       // dado vindo do IMEM
    input [1:0] i_Write_Back_Sel,
    input i_PC_Sel,                  // 1 = alvo da ULA, 0 = PC+4
    input i_PC_Write,                // habilita a atualização do PC
    input i_IR_Write,                // habilita a captura do IR (Fetch)
    input i_Write_Enable,            // habilita a escrita no banco (Write Back)
    input i_Clk,
    input i_Rst,

    output [31:0] o_IR_Output,
    output [31:0] o_PC_Output,
    output [31:0] o_Data_Rs_1,
  	output [31:0] o_Data_Rs_2
);

    /* Instruction Register (IR) */
    reg [31:0] r_IR_Output;
    always @(posedge i_Clk) begin
        if (i_Rst)           r_IR_Output <= `c_IR_NOP;
        else if (i_IR_Write) r_IR_Output <= i_Instruction;
    end

    assign o_IR_Output = r_IR_Output;

    /* Instruction fields */
    wire [4:0] w_Select_Rd = r_IR_Output[11:7];
    wire [4:0] w_Select_Rs_1 = r_IR_Output[19:15];
    wire [4:0] w_Select_Rs_2 = r_IR_Output[24:20];

    /* Program Counter (PC) */
    reg [31:0] r_PC_Output;
    wire [31:0] w_PC_Plus_4 = r_PC_Output + 4;
    wire [31:0] w_PC_Target = {i_ALU_Output[31:1], 1'b0};

    always @(posedge i_Clk) begin
        if(i_Rst) begin
            r_PC_Output <= `c_PC_INITIAL_VALUE;   // reseta o PC
        end

        else if (i_PC_Write) r_PC_Output <= i_PC_Sel ? w_PC_Target : w_PC_Plus_4;
    end

    assign o_PC_Output = r_PC_Output;

    /* Banco de Registradores */
    reg [31:0] r_Registers [1:31]; // registrador x0 é hardwired em zero
    integer i;

    always @(posedge i_Clk) begin
        if(i_Rst) begin
            for(i = 1; i < 32; i = i + 1) begin
                case (i)
                    `c_SP_INDEX:
                      r_Registers[i] <= `c_SP_INITIAL_VALUE;
                    `c_GP_INDEX: 
                      r_Registers[i] <= `c_GP_INITIAL_VALUE;
                    default: 
                      r_Registers[i] <= 32'h0;
                endcase
            end
        end
        
        else if(i_Write_Enable && w_Select_Rd != 5'd0) begin 
            case (i_Write_Back_Sel)
                `c_WRITE_BACK_ALU:
                    r_Registers[w_Select_Rd] <= i_ALU_Output;
                `c_WRITE_BACK_PC:
                    r_Registers[w_Select_Rd] <= w_PC_Plus_4;
                default: 
                    r_Registers[w_Select_Rd] <= i_Memory_Data;
            endcase
        end
    end

    // Leitura dos registradores, verifica se o índice é 0 (registrador x0)
    assign o_Data_Rs_1 = (w_Select_Rs_1 != 5'd0) ? r_Registers[w_Select_Rs_1] : 32'h0;
    assign o_Data_Rs_2 = (w_Select_Rs_2 != 5'd0) ? r_Registers[w_Select_Rs_2] : 32'h0;

endmodule
