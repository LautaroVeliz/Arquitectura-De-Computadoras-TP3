`timescale 1ns / 1ps

module Test
(
    input   wire        clk,
    input   wire        reset
);

// REGISTROS
reg [31:0] PC_reg;      // PC registro

// CABLES
// Escritura de la memoria
wire [31:0] in_bus = 0;
wire        input_flag = 0;
// IF
wire [31:0] PC;         // Contador de Programa
wire [31:0] PC_next;    // Siguiente PC
wire [31:0] IMDR;       // Lectura de datos de la Memoria de Instrucciones
wire [31:0] Inst;       // Instruccion
wire        Sel_NOP = 0;    // Cargar intruccion NOP
wire        No_IF_load = 0; // Flag del Detector de riego para no cargar la interfaz IF/ID ni el PC
wire        Jump_flag = 0;  // Flag del Control principal para indicar un salto

// IF_ID
wire [31:0] PC_Jump = 16;    // Contador de Programa generado por un salto

// ID
wire [31:0] PC_ID;    // Contador de Programa generado por un salto
wire [31:0] IR;    // Contador de Programa generado por un salto

// Acciones en el clock
always @( posedge clk , posedge reset) 
begin
    if (reset) 
        PC_reg <= 0;        // PC va a 0 al reinicio
    else 
        begin
            if (~No_IF_load)
                PC_reg <= Jump_flag ? PC_Jump : PC_next; // PC aumenta en cada ciclo
        end 
end 

// MODULOS
// IF
InstructionMemory #() 
ins_memory (
    .clk (clk),         // Clock
    .reset (reset),     // Reset
    .WR (input_flag),   // Flag de Escritura/Lectura                FALTAAAA
    .WR_BUS (in_bus),   // Bus de Escritura/Lectura                 FALTAAAA
    .ADDR(PC),          // Direccionamiento 
    
    .DR (IMDR)           // Data Read 
);

// IF/ID
IF_ID_Interface #() 
if_id (
    .clk (clk),         // Clock
    .reset (reset),     // Reset
    .PC_in (PC_next),   // PC input
    .IR_in (Inst),      // Intruction input
    .no_load (No_IF_load),// Flag de carga     FALTA LA UNIDAD DE CONTROL DE RIESGO  

    .PC_out(PC_ID),     // PC output
    .IR_out(IR)         // Intruction output
);

// ASIGNACIONES
// IF
assign PC = PC_reg;
assign PC_next = PC + 4;
assign Inst = Sel_NOP ? 0 : IMDR;

endmodule