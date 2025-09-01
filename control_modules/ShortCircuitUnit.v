`timescale 1ns / 1ps

module ShortCircuitUnit
(
    //input   wire        clk,                        // Clock
    input   wire        reset,                      // Reset

    input   wire [4:0]  in_addr_rs_reg_id,              // Direccion del registro rs usado en la etapa ID
    input   wire [4:0]  in_addr_rt_reg_id,              // Direccion del registro rt usado en la etapa ID
    input   wire [4:0]  in_addr_rs_reg_ex,              // Direccion del registro rs usado en la etapa EX
    input   wire [4:0]  in_addr_rt_reg_ex,              // Direccion del registro rt usado en la etapa EX
    input   wire [4:0]  in_addr_dest_reg_ex,            // Direccion del registro destino definido en la etapa EX
    input   wire        in_reg_write_flag_ex,           // Valor del flag de escritura de registro pasando en la etapa EX
    input   wire        in_reg_write_flag_m,            // Valor del flag de escritura de registro pasando en la etapa M
    input   wire [4:0]  in_addr_dest_reg_m,             // Direccion del registro destino en la etapa M
    input   wire        in_mem_read_flag_m,             // Valor del flag de lectura de memoria pasando en la etapa M
    input   wire [4:0]  in_addr_dest_reg_wb,            // Direccion del registro destino en la etapa WB
    input   wire        in_reg_write_flag_wb,           // Valor del flag de escritura de registro pasando en la etapa WB

    output  wire        out_advance_rs_beq_flag,        // Flag de alerta de que se debe adelantar el valor del registro rs para una intruccion BEQ o BNE
    output  wire        out_advance_rt_beq_flag,        // Flag de alerta de que se debe adelantar el valor del registro rt para una intruccion BEQ o BNE
    output  wire [1:0]  out_selector_rs_to_advance_id,  // Selecciona desde donde se adelanta el valor del registro rs en instrucciones de salto
    output  wire [1:0]  out_selector_rt_to_advance_id,  // Selecciona desde donde se adelanta el valor del registro rt en instrucciones de salto
    output  wire [1:0]  out_selector_rs_to_advance_ex,  // Selecciona desde donde se adelanta el valor del registro rs en instrucciones ejecutandose en la etapa EX
    output  wire [1:0]  out_selector_rt_to_advance_ex   // Selecciona desde donde se adelanta el valor del registro rt en instrucciones ejecutandose en la etapa EX
);

reg         advance_rs_beq_flag_reg;
reg         advance_rt_beq_flag_reg;
reg [1:0]   selector_rs_to_advance_id_reg;
reg [1:0]   selector_rt_to_advance_id_reg;
reg [1:0]   selector_rs_to_advance_ex_reg;
reg [1:0]   selector_rt_to_advance_ex_reg;

always @(*) 
begin
    if (reset) begin
        advance_rs_beq_flag_reg = 0;
        advance_rt_beq_flag_reg = 0;
        selector_rs_to_advance_id_reg = 0;
        selector_rt_to_advance_id_reg = 0;
        selector_rs_to_advance_ex_reg = 0;
        selector_rt_to_advance_ex_reg = 0;
    end else begin
        advance_rs_beq_flag_reg = ((in_addr_rs_reg_id == in_addr_dest_reg_ex) && (in_reg_write_flag_ex)) ||
                                   ((in_addr_rs_reg_id == in_addr_dest_reg_m) && (in_mem_read_flag_m)) ||
                                   ((in_addr_rs_reg_id == in_addr_dest_reg_m) && (in_reg_write_flag_m));
                                   
        advance_rt_beq_flag_reg = ((in_addr_rt_reg_id == in_addr_dest_reg_ex) && (in_reg_write_flag_ex)) ||
                                   ((in_addr_rt_reg_id == in_addr_dest_reg_m) && (in_mem_read_flag_m)) ||
                                   ((in_addr_rt_reg_id == in_addr_dest_reg_m) && (in_reg_write_flag_m));

        selector_rs_to_advance_id_reg = ((in_addr_rs_reg_id == in_addr_dest_reg_ex) && (in_reg_write_flag_ex)) ? 2'b00 :
                                         ((in_addr_rs_reg_id == in_addr_dest_reg_m) && (in_mem_read_flag_m)) ? 2'b01 :
                                         ((in_addr_rs_reg_id == in_addr_dest_reg_m) && (in_reg_write_flag_m)) ? 2'b10 : 2'b11;
        selector_rt_to_advance_id_reg = ((in_addr_rt_reg_id == in_addr_dest_reg_ex) && (in_reg_write_flag_ex)) ? 2'b00 :
                                         ((in_addr_rt_reg_id == in_addr_dest_reg_m) && (in_mem_read_flag_m)) ? 2'b01 :
                                         ((in_addr_rt_reg_id == in_addr_dest_reg_m) && (in_reg_write_flag_m)) ? 2'b10 : 2'b11;

        selector_rs_to_advance_ex_reg = ((in_addr_rs_reg_ex == in_addr_dest_reg_m) && (in_reg_write_flag_m)) ? 2'b10 :
                                         ((in_addr_rs_reg_ex == in_addr_dest_reg_wb) && (in_reg_write_flag_wb)) ? 2'b01 : 2'b00;

        selector_rt_to_advance_ex_reg = ((in_addr_rt_reg_ex == in_addr_dest_reg_m) && (in_reg_write_flag_m)) ? 2'b10 :
                                         ((in_addr_rt_reg_ex == in_addr_dest_reg_wb) && (in_reg_write_flag_wb)) ? 2'b01 : 2'b00;
    end
end

assign out_advance_rs_beq_flag = advance_rs_beq_flag_reg;
assign out_advance_rt_beq_flag = advance_rt_beq_flag_reg;
assign out_selector_rs_to_advance_id = selector_rs_to_advance_id_reg;
assign out_selector_rt_to_advance_id = selector_rt_to_advance_id_reg;
assign out_selector_rs_to_advance_ex = selector_rs_to_advance_ex_reg;
assign out_selector_rt_to_advance_ex = selector_rt_to_advance_ex_reg;

endmodule
