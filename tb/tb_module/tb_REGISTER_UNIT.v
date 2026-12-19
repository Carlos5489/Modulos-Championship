`timescale 1ns/1ps

// Testbench unitário: REGISTER_UNIT (IR + PC + banco de registradores + mux de WB)
module testbench();

    localparam [31:0] c_PC_INITIAL_VALUE  = 32'h0040_0000;
    localparam [31:0] c_IR_NOP            = 32'h0000_0013;
    localparam [4:0]  c_SP_INDEX          = 5'd2;
    localparam [4:0]  c_GP_INDEX          = 5'd3;
    localparam [31:0] c_SP_INITIAL_VALUE  = 32'h1001_1FFC;
    localparam [31:0] c_GP_INITIAL_VALUE  = 32'h1001_0800;
    localparam [6:0]  c_OP_REG            = 7'b0110011;
    localparam [2:0]  c_WRITE_BACK_ALU    = 3'b000;
    localparam [2:0]  c_WRITE_BACK_PC     = 3'b001;
    localparam [2:0]  c_WRITE_BACK_MEMORY = 3'b010;
    localparam [2:0]  c_WRITE_BACK_MULT   = 3'b011;
    localparam [2:0]  c_WRITE_BACK_CRC    = 3'b100;
    localparam        c_PC_SEL_PLUS4      = 1'b0;
    localparam        c_PC_SEL_TARGET     = 1'b1;

    reg         r_Clk = 1'b0, r_Rst = 1'b1;
    reg  [31:0] r_Mem, r_ALU, r_Mult, r_CRC, r_Instr;
    reg  [2:0]  r_WB_Sel;
    reg         r_PC_Sel, r_PC_Write, r_IR_Write, r_Write_Enable;
    wire [31:0] w_IR, w_PC, w_Rs1, w_Rs2;

    always #5 r_Clk = ~r_Clk;

    top dut (
        .i_Memory_Data(r_Mem), .i_ALU_Output(r_ALU), .i_Mult_Result(r_Mult), .i_CRC_Result(r_CRC),
        .i_Instruction(r_Instr), .i_Write_Back_Sel(r_WB_Sel), .i_PC_Sel(r_PC_Sel),
        .i_PC_Write(r_PC_Write), .i_IR_Write(r_IR_Write), .i_Write_Enable(r_Write_Enable),
        .i_Clk(r_Clk), .i_Rst(r_Rst),
        .o_IR_Output(w_IR), .o_PC_Output(w_PC), .o_Data_Rs_1(w_Rs1), .o_Data_Rs_2(w_Rs2)
    );

    integer errors = 0, checks = 0, i;
    reg [31:0] r_Model [0:31];
    reg [31:0] r_Val, r_PC_Exp;
    reg [4:0]  r_Rd, r_A, r_B;

    task t_Check(input [31:0] got, input [31:0] exp, input [8*20-1:0] name);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("ERRO %0s: %h (esperado %h) em t=%0t", name, got, exp, $time);
            end
        end
    endtask

    task t_Load_IR(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        begin
            r_Instr = {7'b0, rs2, rs1, 3'b000, rd, c_OP_REG};
            r_IR_Write = 1'b1; @(posedge r_Clk); #1 r_IR_Write = 1'b0;
        end
    endtask

    task t_Write(input [4:0] rd, input [2:0] sel);
        begin
            t_Load_IR(rd, rd, 5'd0);
            r_WB_Sel = sel; r_Write_Enable = 1'b1; @(posedge r_Clk); #1 r_Write_Enable = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("testbench.vcd");
        $dumpvars(0, testbench);

        r_Mem = 32'hAAAA_0001; r_ALU = 32'h0040_0011; r_Mult = 32'h1111_2222; r_CRC = 32'h0000_1E82;
        r_Instr = 0; r_WB_Sel = 0; r_PC_Sel = 0; r_PC_Write = 0; r_IR_Write = 0; r_Write_Enable = 0;

        repeat (2) @(posedge r_Clk); #1 r_Rst = 1'b0;
        t_Check(w_PC, c_PC_INITIAL_VALUE, "PC reset");
        t_Check(w_IR, c_IR_NOP,           "IR reset (NOP)");
        t_Load_IR(5'd0, c_SP_INDEX, c_GP_INDEX);
        t_Check(w_Rs1, c_SP_INITIAL_VALUE, "sp reset");
        t_Check(w_Rs2, c_GP_INITIAL_VALUE, "gp reset");
        t_Load_IR(5'd0, 5'd1, 5'd31);
        t_Check(w_Rs1, 32'h0, "x1 reset");
        t_Check(w_Rs2, 32'h0, "x31 reset");

        t_Write(5'd5, c_WRITE_BACK_ALU);    t_Check(w_Rs1, r_ALU,        "WB ULA");
        t_Write(5'd6, c_WRITE_BACK_PC);     t_Check(w_Rs1, w_PC + 32'd4, "WB PC+4");
        t_Write(5'd7, c_WRITE_BACK_MEMORY); t_Check(w_Rs1, r_Mem,        "WB memoria");
        t_Write(5'd8, c_WRITE_BACK_MULT);   t_Check(w_Rs1, r_Mult,       "WB MULT");
        t_Write(5'd9, c_WRITE_BACK_CRC);    t_Check(w_Rs1, r_CRC,        "WB CRC");

        t_Write(5'd0, c_WRITE_BACK_ALU);    t_Check(w_Rs1, 32'h0, "x0 continua 0");

        t_Load_IR(5'd5, 5'd5, 5'd0);
        r_ALU = 32'hDEAD_BEEF; r_WB_Sel = c_WRITE_BACK_ALU; @(posedge r_Clk); #1;
        t_Check(w_Rs1, 32'h0040_0011, "sem rf_we");

        r_Instr = 32'hFFFF_FFFF; @(posedge r_Clk); #1;
        t_Check(w_IR, {7'b0, 5'd0, 5'd5, 3'b000, 5'd5, c_OP_REG}, "IR mantido");

        r_PC_Exp = w_PC; @(posedge r_Clk); #1;           t_Check(w_PC, r_PC_Exp,         "PC mantido");
        r_PC_Sel = c_PC_SEL_PLUS4; r_PC_Write = 1;
        @(posedge r_Clk); #1 r_PC_Write = 0;             t_Check(w_PC, r_PC_Exp + 32'd4, "PC+4");
        r_ALU = 32'h0040_0101; r_PC_Sel = c_PC_SEL_TARGET; r_PC_Write = 1;
        @(posedge r_Clk); #1 r_PC_Write = 0;             t_Check(w_PC, 32'h0040_0100,    "PC alvo bit0=0");

        for (i = 0; i < 32; i = i + 1) r_Model[i] = 32'h0;
        r_Model[c_SP_INDEX] = c_SP_INITIAL_VALUE; r_Model[c_GP_INDEX] = c_GP_INITIAL_VALUE;
        r_Model[5] = 32'h0040_0011; r_Model[6] = 32'h0040_0004; r_Model[7] = 32'hAAAA_0001;
        r_Model[8] = 32'h1111_2222; r_Model[9] = 32'h0000_1E82;
        for (i = 0; i < 2000; i = i + 1) begin
            r_Rd = $random; r_Val = $random;
            r_ALU = r_Val; t_Write(r_Rd, c_WRITE_BACK_ALU);
            if (r_Rd != 0) r_Model[r_Rd] = r_Val;
            r_A = $random; r_B = $random; t_Load_IR(5'd0, r_A, r_B);
            t_Check(w_Rs1, r_Model[r_A], "leitura rs1");
            t_Check(w_Rs2, r_Model[r_B], "leitura rs2");
        end

        r_Rst = 1'b1; @(posedge r_Clk); #1 r_Rst = 1'b0;
        t_Check(w_PC, c_PC_INITIAL_VALUE, "PC apos reset");
        t_Load_IR(5'd0, 5'd10, c_SP_INDEX);
        t_Check(w_Rs1, 32'h0, "x10 apos reset");
        t_Check(w_Rs2, c_SP_INITIAL_VALUE, "sp apos reset");

        $display("tb_REGISTER_UNIT: %0d verificacoes, %0d erros", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end

endmodule