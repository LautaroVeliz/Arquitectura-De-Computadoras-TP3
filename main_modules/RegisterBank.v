`timescale 1ns / 1ps

module RegisterBank
(
    input   wire        clk,                // Clock
    input   wire        reset,              // Reset

    input   wire        in_read_write_flag, // Flag de Escritura 
    input   wire [4:0]  in_addr_a,          // Direccion del registro A
    input   wire [4:0]  in_addr_b,          // Direccion del registro B
    input   wire [4:0]  in_addr_write,      // Direccion del registro a escribir
    input   wire [31:0] in_write_bus,       // Bus del registro a escribir
    input   wire [4:0]  in_addr_read_debug, // Direccion del registro a leer en modo debug

    output  wire [31:0] out_reg_val_a,      // Bus del registro A
    output  wire [31:0] out_reg_val_b,      // Bus del registro B
    output  wire [31:0] out_reg_val_debug   // Bus del registro a leer en modo debug
);

integer i;

reg [31:0] internal_registers_reg [31:0];   // Arreglo de 32 registros de 32 bits

always @(negedge clk)
begin
// Escribir registros
    if (in_read_write_flag)
        internal_registers_reg[in_addr_write] <= in_write_bus;
end 

// Limpiar banco de registros en reset
// always @(posedge reset)
// begin
//     for (i = 0; i < 32; i = i + 1) begin
//         internal_registers_reg[i] <= 0;
//     end
// end

// Asignacion de los registros seleccionados a los buses
assign out_reg_val_a        = internal_registers_reg[in_addr_a];
assign out_reg_val_b        = internal_registers_reg[in_addr_b];
assign out_reg_val_debug    = internal_registers_reg[in_addr_read_debug];

endmodule