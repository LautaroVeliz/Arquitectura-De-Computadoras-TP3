`timescale 1ns / 1ps

module ID_EX_Interface
(
    input   wire        clk,        // Clock
    input   wire        reset,      // Reset
    
    input   wire [5:0]  wb_ctr_in,  // Control de escritura de registros input
    input   wire [2:0]  m_ctr_in,   // Control de acceso a memoria input
    input   wire [4:0]  ex_ctr_in,  // Control de ejecucion input
    input   wire [31:0] pc_ret_in,  // PC a guardar por JAL o JALR input
    input   wire [31:0] bus_a_in,   // Bus de entrada del registro A
    input   wire [31:0] bus_b_in,   // Bus de entrada del registro B
    input   wire [31:0] ext_ins_in, // Extended Less Significant Instruction Half input
    input   wire [4:0]  rs_in,      // Bus de entrada de la direccion del registro rs
    input   wire [4:0]  rt_in,      // Bus de entrada de la direccion del registro rt
    input   wire [4:0]  rd_in,      // Bus de entrada de la direccion del registro rd
    
    output  wire [5:0]  wb_ctr_out, // Control de escritura de registros output
    output  wire [2:0]  m_ctr_out,  // Control de acceso a memoria output
    output  wire        reg_dest,   // Selector de registro de destino
    output  wire        alu_src,    // Selector de operando B de ALU
    output  wire [2:0]  alu_op,     // Selector operacion de ALU
    output  wire [31:0] pc_ret_out, // PC a guardar por JAL o JALR output
    output  wire [31:0] bus_a_out,  // Bus de salida del registro A
    output  wire [31:0] bus_b_out,  // Bus de salida del registro B
    output  wire [31:0] ext_ins_out,// Extended Less Significant Instruction Half output
    output  wire [4:0]  rs_out,     // Bus de salida de la direccion del registro rs
    output  wire [4:0]  rt_out,     // Bus de salida de la direccion del registro rt
    output  wire [4:0]  rd_out      // Bus de salida de la direccion del registro rd
);

reg [5:0]   wb_reg;     // Registro del Control de escritura de registros
reg [2:0]   m_reg;      // Registro del Control de acceso a memoria
reg [4:0]   ex_reg;     // Registro del Control de ejecucion
reg [31:0]  pc_ret_reg; // Registro del PC a guardar por JAL o JALR
reg [31:0]  a_reg;      // Registro del Operando A
reg [31:0]  b_reg;      // Registro del Operando B
reg [31:0]  ext_ins_reg;// Registro de la Extended Less Significant Instruction Half
reg [4:0]   rs_reg;     // Direccion del registro rs usada en la etapa anterior
reg [4:0]   rt_reg;     // Direccion del registro rt usada en la etapa anterior
reg [4:0]   rd_reg;     // Direccion del registro rd usada en la etapa anterior

always @(posedge clk, posedge reset) 
begin
    if (reset) 
        begin 
            // Todos los registros van a 0 al reinicio
            wb_reg      <= 0;
            m_reg       <= 0;
            ex_reg      <= 0;
            pc_ret_reg  <= 0;            
            a_reg       <= 0;
            b_reg       <= 0;
            ext_ins_reg <= 0;
            rs_reg      <= 0;
            rt_reg      <= 0;
            rd_reg      <= 0;
        end 
    else 
        begin 
            // Carga de los registros
            wb_reg      <= wb_ctr_in;
            m_reg       <= m_ctr_in;
            ex_reg      <= ex_ctr_in;
            pc_ret_reg  <= pc_ret_in;
            a_reg       <= bus_a_in;
            b_reg       <= bus_b_in;
            ext_ins_reg <= ext_ins_in;
            rs_reg      <= rs_in;
            rt_reg      <= rt_in;
            rd_reg      <= rd_in;
        end 
end

assign wb_ctr_out   = wb_reg;
assign m_ctr_out    = m_reg;
assign reg_dest     = ex_reg [4];
assign alu_src      = ex_reg [3];
assign alu_op       = ex_reg [2:0];
assign pc_ret_out   = pc_ret_reg;
assign bus_a_out    = a_reg;
assign bus_b_out    = b_reg;
assign ext_ins_out  = ext_ins_reg;
assign rs_out       = rs_reg;
assign rt_out       = rt_reg;
assign rd_out       = rd_reg;

endmodule