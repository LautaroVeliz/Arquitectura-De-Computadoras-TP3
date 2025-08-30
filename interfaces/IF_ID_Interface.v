`timescale 1ns / 1ps

module IF_ID_Interface
(
    input   wire        clk,        // Clock
    input   wire        reset,      // Reset
    
    input   wire [31:0] in_PC_val,          // PC input
    input   wire [31:0] in_instruction,      // Intruccion input
    input   wire        in_load_risk_flag,  // Flag de no carga

    output  wire [31:0] out_PC_val,     // PC output
    output  wire [31:0] out_instruction      // Intruccion output
);

reg [31:0] PC_val_reg;  // PC registro
reg [31:0] instruction_reg;  // Intruccion registro

always @(posedge clk, posedge reset) 
begin
    if (reset) 
        begin 
            // Todos los registros van a 0 al reinicio
            PC_val_reg <= 0;
            instruction_reg <= 0;
        end 
    else 
        begin 
            // Carga de los registros
            if (~in_load_risk_flag)
            begin
                PC_val_reg <= in_PC_val;
                instruction_reg <= in_instruction;
            end
        end 
end

assign out_PC_val = PC_val_reg;
assign out_instruction = instruction_reg;

endmodule