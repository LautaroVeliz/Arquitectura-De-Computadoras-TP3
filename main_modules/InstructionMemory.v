`timescale 1ns / 1ps

module InstructionMemory #(
    parameter BUS_ADDR_SIZE = 9
)
(
    input   wire        clk,                // Clock
    input   wire        reset,              // Reset

    input   wire        in_write_flag,      // 1: Escribir
    input   wire [31:0] in_write_inst_bus,  // Bus de Escritura de instrucciones
    input   wire [BUS_ADDR_SIZE-1:0] in_write_addr,      // Bus de direccionamiento de Escritura de instrucciones
    input   wire [BUS_ADDR_SIZE-1:0] in_addr_read,            // Bus de direccionamiento de Lectura de instrucciones

    output  wire [31:0] out_data_read       // Salida de instrucción leida
);

integer i;

reg [7:0] reg_memory [(2**BUS_ADDR_SIZE)-1:0];   // Matriz de memoria

always @(posedge clk)
begin
    if (reset) begin
        for (i = 0; i < (2**BUS_ADDR_SIZE); i = i + 1) begin
            reg_memory[i] <= 0;
        end
    end else begin
        if (in_write_flag) begin
            reg_memory[in_write_addr]   <= in_write_inst_bus[7:0];
            reg_memory[in_write_addr+1] <= in_write_inst_bus[15:8];
            reg_memory[in_write_addr+2] <= in_write_inst_bus[23:16];
            reg_memory[in_write_addr+3] <= in_write_inst_bus[31:24];
        end
    end
end

assign out_data_read = {reg_memory[in_addr_read+3], reg_memory[in_addr_read+2], reg_memory[in_addr_read+1], reg_memory[in_addr_read]};    // Asignacion de la instruccion en salida

endmodule