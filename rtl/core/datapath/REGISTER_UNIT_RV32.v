module REGISTER_UNIT (
    input  [31:0] i_Memory_Data,      // dado do load (LSU)
    input  [31:0] i_ALU_Output,       // resultado da ULA (também é o alvo do PC)
    input  [31:0] i_Mult_Result,      // resultado do MULT
    input  [31:0] i_CRC_Result,       // resultado do CRC
    input  [31:0] i_Instruction,      // data_o do barramento (instrução lida)
    input  [2:0]  i_Write_Back_Sel,
    input         i_PC_Sel,           // 1 = alvo da ULA, 0 = PC+4
    input         i_PC_Write,
    input         i_IR_Write,
    input         i_Write_Enable,
    input         i_Clk,
    input         i_Rst,

    output [31:0] o_IR_Output,
    output [31:0] o_PC_Output,
    output [31:0] o_Data_Rs_1,
    output [31:0] o_Data_Rs_2
);

    localparam [31:0] c_PC_INITIAL_VALUE = 32'h0040_0000;
    localparam [31:0] c_IR_NOP           = 32'h0000_0013;
    localparam [4:0]  c_SP_INDEX         = 5'd2;
    localparam [4:0]  c_GP_INDEX         = 5'd3;
    localparam [31:0] c_SP_INITIAL_VALUE = 32'h1001_1FFC;
    localparam [31:0] c_GP_INITIAL_VALUE = 32'h1001_0800;

    localparam [2:0]  c_WRITE_BACK_ALU    = 3'b000;
    localparam [2:0]  c_WRITE_BACK_PC     = 3'b001;
    localparam [2:0]  c_WRITE_BACK_MEMORY = 3'b010;
    localparam [2:0]  c_WRITE_BACK_MULT   = 3'b011;
    localparam [2:0]  c_WRITE_BACK_CRC    = 3'b100;

    localparam        c_PC_SEL_TARGET     = 1'b1;

    /* Instruction Register (IR) */
    reg [31:0] r_IR_Output;
    always @(posedge i_Clk) begin
        if (i_Rst)           r_IR_Output <= c_IR_NOP;
        else if (i_IR_Write) r_IR_Output <= i_Instruction;
    end
    assign o_IR_Output = r_IR_Output;

    /* Campos da instrução */
    wire [4:0] w_Select_Rd   = r_IR_Output[11:7];
    wire [4:0] w_Select_Rs_1 = r_IR_Output[19:15];
    wire [4:0] w_Select_Rs_2 = r_IR_Output[24:20];

    /* Program Counter (PC) */
    reg  [31:0] r_PC_Output;
    wire [31:0] w_PC_Plus_4 = r_PC_Output + 32'd4;
    wire [31:0] w_PC_Target = {i_ALU_Output[31:1], 1'b0};

    always @(posedge i_Clk) begin
        if (i_Rst)           r_PC_Output <= c_PC_INITIAL_VALUE;
        else if (i_PC_Write) r_PC_Output <= (i_PC_Sel == c_PC_SEL_TARGET) ? w_PC_Target : w_PC_Plus_4;
    end
    assign o_PC_Output = r_PC_Output;

    /* Mux de write back */
    reg [31:0] r_Write_Data;
    always @(*) begin
        case (i_Write_Back_Sel)
            c_WRITE_BACK_ALU:    r_Write_Data = i_ALU_Output;
            c_WRITE_BACK_PC:     r_Write_Data = w_PC_Plus_4;
            c_WRITE_BACK_MEMORY: r_Write_Data = i_Memory_Data;
            c_WRITE_BACK_MULT:   r_Write_Data = i_Mult_Result;
            c_WRITE_BACK_CRC:    r_Write_Data = i_CRC_Result;
            default:             r_Write_Data = i_ALU_Output;
        endcase
    end

    /* Banco de registradores (x0 fixo em zero) */
    reg [31:0] r_Registers [1:31];
    integer i;

    always @(posedge i_Clk) begin
        if (i_Rst) begin
            for (i = 1; i < 32; i = i + 1) begin
                if (i == c_SP_INDEX)      r_Registers[i] <= c_SP_INITIAL_VALUE;
                else if (i == c_GP_INDEX) r_Registers[i] <= c_GP_INITIAL_VALUE;
                else                      r_Registers[i] <= 32'h0;
            end
        end
        else if (i_Write_Enable && w_Select_Rd != 5'd0)
            r_Registers[w_Select_Rd] <= r_Write_Data;
    end

    assign o_Data_Rs_1 = (w_Select_Rs_1 != 5'd0) ? r_Registers[w_Select_Rs_1] : 32'h0;
    assign o_Data_Rs_2 = (w_Select_Rs_2 != 5'd0) ? r_Registers[w_Select_Rs_2] : 32'h0;

endmodule