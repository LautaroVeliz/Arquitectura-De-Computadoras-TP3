`timescale 1ns / 1ps

module DataMemory#(
    parameter MEMORY_SIZE = 512
)
(
    input   wire        clk,                        // Clock
    input   wire        reset,                      // Reset

    input   wire        in_mem_read,                // Flag de Lectura
    input   wire [1:0]  in_mem_write,               // Flag de Escritura
    input   wire [31:0] in_data_write,              // Bus de Escritura
    input   wire [31:0] in_addr_data_read_write,    // Bus de direccionamiento
    input   wire [31:0] in_addr_data_debug_read,    // Direccion del dato a leer en modo debug

    output  wire [31:0] out_data_read,              // Bus de salida
    output  wire [31:0] out_data_debug_read         // Bus del dato a leer en modo debug
);

localparam NotS = 2'b00;
localparam SB   = 2'b01; // Valor de in_mem_write para el cual se guarda solo un byte en memoria
localparam SH   = 2'b10; // Valor de in_mem_write para el cual se guarda media palabra en memoria
localparam SW   = 2'b11; // Valor de in_mem_write para el cual se guarda una palabra en memoria 

integer i;

reg [7:0]   data_memory_regs [MEMORY_SIZE-1:0]; // Registroa de memoria
reg [31:0]  data_read_reg;                      // Registro de bus de salida

always @(posedge clk)
begin
    // Casos de escritura en memoria
    case(in_mem_write)
        NotS: begin
            if (in_mem_read) data_read_reg <= {data_memory_regs[in_addr_data_read_write+3], data_memory_regs[in_addr_data_read_write+2], data_memory_regs[in_addr_data_read_write+1], data_memory_regs[in_addr_data_read_write]};
        end
        SB : data_memory_regs[in_addr_data_read_write]   <= in_data_write[7:0];
        SH : begin
                data_memory_regs[in_addr_data_read_write]   <= in_data_write[7:0];
                data_memory_regs[in_addr_data_read_write+1] <= in_data_write[15:8];
            end
        SW : begin
                data_memory_regs[in_addr_data_read_write]   <= in_data_write[7:0];
                data_memory_regs[in_addr_data_read_write+1] <= in_data_write[15:8];
                data_memory_regs[in_addr_data_read_write+2] <= in_data_write[23:16];
                data_memory_regs[in_addr_data_read_write+3] <= in_data_write[31:24];
            end
    endcase
end

// always @(negedge clk)
// begin
//     // Lectura de la memoria de datos
//     if (in_mem_read)
//         data_read_reg <= {data_memory_regs[in_addr_data_read_write+3], data_memory_regs[in_addr_data_read_write+2], data_memory_regs[in_addr_data_read_write+1], data_memory_regs[in_addr_data_read_write]};

// end

always @(posedge reset)
begin
    // Todos los registros van a 0 al reinicio
    for (i = 0; i < MEMORY_SIZE; i = i + 1) begin
        data_memory_regs[i] <= 0;
    end
    data_read_reg        <= 0;
end

// Asignaciones
assign out_data_read        = data_read_reg;
assign out_data_debug_read  = {data_memory_regs[in_addr_data_debug_read+3], data_memory_regs[in_addr_data_debug_read+2], data_memory_regs[in_addr_data_debug_read+1], data_memory_regs[in_addr_data_debug_read]};;

endmodule