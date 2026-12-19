`include "rvbl2_defines.vh"

module LSU(
    input  [31:0] core_data_o, core_address_o, mem_data_o,
    output reg [31:0] mem_data_i, core_data_i,
    output [31:0] mem_address_i,
    input  [2:0] op_size_o,
    output reg [3:0] byte_write_i
    );
    
    // Parâmetros relacionado ao byte a ser acessado nas instruções lb, lbu e sb
    localparam BYTE_1 = 2'b00;
    localparam BYTE_2 = 2'b01;
    localparam BYTE_3 = 2'b10;
    localparam BYTE_4 = 2'b11;
    
    // Passagem de endereço do núcleo para a memória. 
    // Os dois bits menos significativos são ignorados, uma vez que representam apenas o byte a ser lido/escrito
    assign mem_address_i = {core_address_o[31:2],2'b00};
    
    // Implementação das Instruções de Load
    always @(*) begin
    
        // Valor padrão
        core_data_i = 32'b0;
    
        case (op_size_o)
        
            // LB
            `c_F3_LB: begin
                case (core_address_o[1:0])
                    BYTE_1: core_data_i = {{24{mem_data_o[7]}}, mem_data_o[7:0]};
                    BYTE_2: core_data_i = {{24{mem_data_o[15]}}, mem_data_o[15:8]};
                    BYTE_3: core_data_i = {{24{mem_data_o[23]}}, mem_data_o[23:16]};
                    BYTE_4: core_data_i = {{24{mem_data_o[31]}}, mem_data_o[31:24]};
                    default: core_data_i = 32'b0;
                endcase
            end
            
            // LH
            `c_F3_LH: begin
                if (core_address_o[1])
                    core_data_i = {{16{mem_data_o[31]}}, mem_data_o[31:16]};
                else
                    core_data_i = {{16{mem_data_o[15]}}, mem_data_o[15:0]};
            end
            
            // LW
            `c_F3_LW: core_data_i = mem_data_o;
            
            // LBU
            `c_F3_LBU: begin
                case (core_address_o[1:0])
                    BYTE_1: core_data_i = {24'b0, mem_data_o[7:0]};
                    BYTE_2: core_data_i = {24'b0, mem_data_o[15:8]};
                    BYTE_3: core_data_i = {24'b0, mem_data_o[23:16]};
                    BYTE_4: core_data_i = {24'b0, mem_data_o[31:24]};
                    default: core_data_i = 32'b0;
                endcase
            end
            
            // LHU
            `c_F3_LHU: begin
                if (core_address_o[1])
                    core_data_i = {16'b0, mem_data_o[31:16]};
                else
                    core_data_i = {16'b0, mem_data_o[15:0]};
            end
            
            default: core_data_i = 32'b0;
            
        endcase 
    end
    
    // Implementação das Instruções de Store
    always @(*) begin
    
        // Valores padrão
        mem_data_i  = 32'b0;
        byte_write_i = 4'b0000;
    
        case (op_size_o)
        
            // SB
            `c_F3_SB: begin
                case (core_address_o[1:0])
                    BYTE_1: begin
                        mem_data_i = {24'b0, core_data_o[7:0]};
                        byte_write_i = 4'b0001;
                    end
                    BYTE_2: begin
                        mem_data_i = {16'b0, core_data_o[7:0], 8'b0};
                        byte_write_i = 4'b0010;
                    end
                    BYTE_3: begin
                        mem_data_i = {8'b0, core_data_o[7:0], 16'b0};
                        byte_write_i = 4'b0100;
                    end
                    BYTE_4: begin
                        mem_data_i = {core_data_o[7:0], 24'b0};
                        byte_write_i = 4'b1000;
                    end
                    default: begin
                        mem_data_i = 32'b0;
                        byte_write_i = 4'b0000;
                    end
                endcase
            end
            
            // SH
            `c_F3_SH: begin
                if (core_address_o[1]) begin 
                    mem_data_i = {core_data_o[15:0],16'b0};
                    byte_write_i = 4'b1100;
                end 
                else begin 
                    mem_data_i = {16'b0, core_data_o[15:0]};
                    byte_write_i = 4'b0011;
                end
            end
            
            // SW
            `c_F3_SW: begin
                mem_data_i = core_data_o;
                byte_write_i = 4'b1111;
            end
            
            default: begin
                mem_data_i = 32'b0;
                byte_write_i = 4'b0000;
            end
        
        endcase        
    end    
    
endmodule
