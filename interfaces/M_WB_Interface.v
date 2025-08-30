`timescale 1ns / 1ps

module M_WB_Interface
(
    input   wire        clk,        // Clock
    input   wire        reset,      // Reset

    input   wire [5:0]  wb_ctr_in,  // Control de escritura de registros input
    input   wire [31:0] pc_ret_in,  // PC a guardar por JAL o JALR input input
    input   wire [31:0] data_in,    // Bus de entrada del valor leido en memoria
    input   wire [31:0] result_in,  // Bus de entrada del resultado de la ALU
    input   wire [4:0]  rt_rd_in,   // Bus de entrada de la direccion del registro de destino
    
    output  wire [1:0]  load_type,      // Flag tipo de carga de dato a registro
    output  wire        reg_write_flag, // Flag de escritura de registro
    output  wire [1:0]  sel_save_data,  // Seleccionar entre data, result y PC_ret
    output  wire [31:0] pc_ret_out,     // PC retanch output
    output  wire [31:0] data_out,       // Bus de salida del valor leido en memoria
    output  wire [31:0] result_out,     // Bus de salida del resultado de la ALU
    output  wire [4:0]  rt_rd_out       // Bus de salida de la direccion del registro de destino
);

reg [2:0]   wb_reg;     // Registro del Control de escritura de registros
reg [31:0]  pc_ret_reg; // PC retanch register
reg [31:0]  result_reg; // Registro del resultado
reg [31:0]  data_reg;   // Registro del valorleido en memoria
reg [31:0]  rt_rd_reg;  // Registro de la direccion del registro de destino

always @(posedge clk, posedge reset) 
begin
    if (reset) 
        begin 
            // Todos los registros van a 0 al reinicio
            wb_reg      <= 0;
            pc_ret_reg  <= 0;
            data_reg    <= 0;
            result_reg  <= 0;   
            rt_rd_reg   <= 0;
        end 
    else 
        begin 
            // Carga de los registros
            wb_reg      <= wb_ctr_in;
            pc_ret_reg  <= pc_ret_in;
            data_reg    <= data_in;
            result_reg  <= result_in;   
            rt_rd_reg   <= rt_rd_in;
        end 
end

assign load_type        = wb_reg[5:3];
assign reg_write_flag   = wb_reg[2];
assign sel_save_data    = wb_reg[1:0];
assign pc_ret_out       = pc_ret_reg;
assign data_out         = data_reg;
assign result_out       = result_reg;
assign rt_rd_out        = rt_rd_reg;

endmodule