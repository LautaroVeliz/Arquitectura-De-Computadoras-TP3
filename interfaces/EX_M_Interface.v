`timescale 1ns / 1ps

module EX_M_Interface
(
    input   wire        clk,        // Clock
    input   wire        reset,      // Reset
    
    input   wire [5:0]  wb_ctr_in,  // Control de escritura de registros input
    input   wire [2:0]  m_ctr_in,   // Control de acceso a memoria input
    input   wire [31:0] pc_ret_in,  // PC a guardar por JAL o JALR input
    input   wire [31:0] result_in,  // Bus de entrada del resultado de la ALU
    input   wire [31:0] rt_val_in,  // Bus de entrada del valor del registro rt
    input   wire [4:0]  rt_rd_in,   // Bus de entrada de la direccion del registro de destino
    
    output  wire [5:0]  wb_ctr_out, // Control de escritura de registros output
    output  wire        mem_read,    // Flag de lectura de memoria
    output  wire [1:0]  mem_write,   // Tipo de escritura en memoria
    output  wire [31:0] pc_ret_out, // PC a guardar por JAL o JALR output
    output  wire [31:0] result_out, // Bus de salida del resultado de la ALU
    output  wire [31:0] rt_val_out, // Bus de salida del valor del registro rt
    output  wire [4:0]  rt_rd_out   // Bus de salida de la direccion del registro de destino
);

reg [5:0]   wb_reg;     // Registro del Control de escritura de registros
reg [2:0]   m_reg;      // Registro del Control de acceso a memoria
reg [31:0]  pc_ret_reg; // Registro del PC a guardar por JAL o JALR
reg [31:0]  result_reg; // Registro del resultado
reg [31:0]  rt_val_reg; // Registro del valor del registro rt
reg [31:0]  rt_rd_reg;  // Registro de la direccion del registro de destino

always @(posedge clk, posedge reset) 
begin
    if (reset) 
        begin 
            // Todos los registros van a 0 al reinicio
            wb_reg      <= 0;
            m_reg       <= 0;
            pc_ret_reg  <= 0;
            result_reg  <= 0;            
            rt_val_reg  <= 0;
            rt_rd_reg   <= 0;
        end 
    else 
        begin 
            // Carga de los registros
            wb_reg      <= wb_ctr_in;
            m_reg       <= m_ctr_in;
            pc_ret_reg  <= pc_ret_in;
            result_reg  <= result_in;            
            rt_val_reg  <= rt_val_in;
            rt_rd_reg   <= rt_rd_in;
        end 
end

assign wb_ctr_out   = wb_reg;
assign mem_read     = m_reg [2];
assign mem_write    = m_reg [1:0];
assign pc_ret_out   = pc_ret_reg;
assign result_out   = result_reg;
assign rt_val_out   = rt_val_reg;
assign rt_rd_out    = rt_rd_reg;

endmodule