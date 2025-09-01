`timescale 1ns / 1ps

`include "jumps_types.vh"

module Processor#(
    parameter DATA_MEM_BUS_ADDR_SIZE = 5,
    parameter INST_MEM_BUS_ADDR_SIZE = 9
)
(
    input   wire        clk,
    input   wire        reset,

    input   wire            in_working_flag,
    input   wire    [INST_MEM_BUS_ADDR_SIZE-1:0]  in_inst_mem_write_addr,
    input   wire    [31:0]  in_inst_mem_write_inst_bus,
    input   wire            in_inst_mem_write_flag,
    input   wire    [4:0]   in_reg_bank_debug_addr,
    input   wire    [DATA_MEM_BUS_ADDR_SIZE-1:0]  in_data_mem_debug_addr,

    output  wire    [31:0]  out_PC_val,
    output  wire    [31:0]  out_reg_bank_debug_val,
    output  wire    [31:0]  out_data_mem_debug_val
);

//---------------------------------------------- IF ----------------------------------------------
wire [31:0] w_intr_mem_data_read;     // Lectura de datos de la Memoria de Instrucciones

reg [31:0] PC_reg;      // PC

//-------------------------------------------- IF/ID ---------------------------------------------
reg [31:0] PC_IF_ID_reg;            // PC registro
reg [31:0] IF_ID_instruction_reg;   // Intruccion registro

//---------------------------------------------- ID ----------------------------------------------
wire [31:0] w_bus_int_reg_A;       // Valor del registro Rs
wire [31:0] w_bus_int_reg_B;       // Valor del registro Rt

wire        w_rs_rt_eq;   // rs == rt ? 1: si son iguales, 0: si no lo son

wire [4:0]  w_addr_rt_ID;      // Valor de la direccion del registro rt

wire [31:0] w_bus_advance_rs_val; // Valor adelantado de estapa para el registro Rs
wire [31:0] w_bus_advance_rt_val; // Valor adelantado de estapa para el registro Rt

wire [31:0] w_bus_rs_val_to_compare; // Valor del registro Rs para ser comparado
wire [31:0] w_bus_rt_val_to_compare; // Valor del registro Rt para ser comparado

wire [31:0] w_ext_sign_inst_ID; // Valor etendido en signo de la mitad baja de la instrucción

//-------------------------------------------- ID/EX ---------------------------------------------
reg [5:0]   wb_ctrl_flags_ID_EX_reg;    // Registro del Control de escritura de registros
reg [2:0]   m_ctrl_flags_ID_EX_reg;     // Registro del Control de acceso a memoria
reg [5:0]   ex_ctrl_flags_ID_EX_reg;    // Registro del Control de ejecucion
reg [31:0]  pc_ret_ID_EX_reg;           // Registro del PC a guardar por JAL o JALR
reg [31:0]  a_ID_EX_reg;                // Registro del Operando A
reg [31:0]  b_ID_EX_reg;                // Registro del Operando B
reg [31:0]  ext_ins_ID_EX_reg;          // Registro de la Extended Less Significant Instruction Half
reg [4:0]   rs_ID_EX_reg;               // Direccion del registro rs usada en la etapa anterior
reg [4:0]   rt_ID_EX_reg;               // Direccion del registro rt usada en la etapa anterior
reg [4:0]   rd_ID_EX_reg;               // Direccion del registro rd usada en la etapa anterior

//---------------------------------------------- EX ----------------------------------------------
wire [31:0] w_bus_operand_A;    // Valor del registro a A
wire [31:0] w_bus_pre_operand_B;// Valor del registro a B primer multiplexor
wire [31:0] w_bus_operand_B;    // Valor del registro a B segundo multiplexor

wire [4:0]  w_reg_dest_addr_EX; // Seleccion de la direccion del registro que sera destino en fase de ejecucion

wire [3:0]  w_alu_ctrl_code;    // Codigo de seleccion de la operacion de la ALU
wire [31:0] w_ALU_result;       // Resultado de la ALU

wire [31:0] w_bus_PC_result_EX; // Resultado de la ALU o valor del PC en EX

// ------------------------------------------ EX/M -------------------------------------------
reg [5:0]   wb_ctrl_flags_EX_M_reg;     // Registro del Control de escritura de registros
reg [2:0]   m_ctrl_flags_EX_M_reg;      // Registro del Control de acceso a memoria
reg [31:0]  pc_result_EX_M_reg;         // Registro del PC a guardar por JAL o JALR
reg [31:0]  rt_val_EX_M_reg;            // Registro del valor del registro rt
reg [4:0]   reg_dest_addr_EX_M_reg;     // Registro de la direccion del registro de destino

//---------------------------------------------- M -----------------------------------------------
wire [31:0] w_bus_data_mem_read_M;         // Palabra tomada de la memoria de datos fase de acceso a memoria

//-------------------------------------------- M/WB ----------------------------------------------
reg [4:0]   wb_ctrl_flags_M_WB_reg;  // Registro del Control de escritura de registros
reg [31:0]  data_M_WB_reg;           // Registro del valorleido en memoria
reg [31:0]  pc_result_M_WB_reg;      // Registro del resultado
reg [4:0]   reg_dest_addr_M_WB_reg;   // Registro de la direccion del registro de destino

//---------------------------------------------- WB ----------------------------------------------
wire [31:0] w_bus_data_to_write_WB;       // Valor del registro a escribir     ARRANCA EN LA ULTIMA ETAPA WB
wire [31:0] w_bus_int_reg_write_val_WB;       // Valor del registro a escribir     ARRANCA EN LA ULTIMA ETAPA WB

//---------------------------------------------- SHORT CIRCUIT UNIT ----------------------------------------------
wire        w_advance_rs_val_flag;
wire        w_advance_rt_val_flag;
wire [1:0]  w_sel_advance_rs_val;
wire [1:0]  w_sel_advance_rt_val;

wire [1:0]  w_sel_advance_op_a_val;
wire [1:0]  w_sel_advance_op_b_val;

//----------------------------------------CONTROL PRINCIPAL---------------------------------------
wire        w_sel_rt_dest_addr;    // Valor de la direccion del registro rt
wire [13:0] w_bus_main_ctrl_flags; // Flags de la unidad de control principal para las siguientes estapas
wire [1:0]  w_sel_jump_type;       // Selector de tipo de salto

//-------------------------------------- DETECTOR DE RIESGO --------------------------------------
wire        w_load_risk_flag; // Bandera de aviso para generar burbuja por caso LOAD




// --------------------------------------------- MODULOS ----------------------------------------------------
// -- IF --
// BUS_ADDR_SIZE(9) = 512 instrucciones 
InstructionMemory #(.BUS_ADDR_SIZE(INST_MEM_BUS_ADDR_SIZE))
ins_memory (
    .clk (clk),             // Clock
    .reset (reset),         // Reset
    .in_write_flag(in_inst_mem_write_flag),      // 1: Escribir
    .in_write_inst_bus(in_inst_mem_write_inst_bus),  // Bus de Escritura de instrucciones
    .in_write_addr(in_inst_mem_write_addr[INST_MEM_BUS_ADDR_SIZE-1:0]),      // Bus de direccionamiento de Escritura de instrucciones
    .in_addr_read(PC_reg[INST_MEM_BUS_ADDR_SIZE-1:0]),         // Bus de direccionamiento de Lectura de instrucciones
    
    .out_data_read(w_intr_mem_data_read)    // Data Read 
);

// -- ID --
RegisterBank #() 
reg_bank (
    .clk (clk),         // Clock
    .reset (reset),     // Reset

    .in_read_write_flag (wb_ctrl_flags_M_WB_reg[1]),// Flag de Escritura/Lectura
    .in_addr_a (IF_ID_instruction_reg [25:21]),     // Direccion del registro A [4:0]
    .in_addr_b (IF_ID_instruction_reg [20:16]),     // Direccion del registro B [4:0]
    .in_addr_write (reg_dest_addr_M_WB_reg),        // Direccion del registro a escribir [4:0]
    .in_write_bus (w_bus_int_reg_write_val_WB),        // Bus del registro a escribir [31:0]
    .in_addr_read_debug(in_reg_bank_debug_addr),

    .out_reg_val_a (w_bus_int_reg_A),               // Bus del registro A [31:0]
    .out_reg_val_b (w_bus_int_reg_B),               // Bus del registro B [31:0]
    .out_reg_val_debug(out_reg_bank_debug_val)
);

// ---------- EX -----
ALUControl #() 
alu_ctrl (
    //.clk (clk),         // Clock
    .reset (reset),     // Reset

    .in_function_code (ext_ins_ID_EX_reg[5:0]),// Entrada del codigo de operacion de la ALU
    .in_alu_op_type (ex_ctrl_flags_ID_EX_reg[2:0]),       // Entrada del operando A

    .out_alu_ctrl_code (w_alu_ctrl_code)    // Salida del bus de resultado
);

ALU #() 
alu (
    //.clk (clk),         // Clock
    .reset (reset),     // Reset

    .in_alu_ctrl (w_alu_ctrl_code),// Entrada del codigo de operacion de la ALU
    .in_data_a (w_bus_operand_A),       // Entrada del operando A
    .in_data_b (w_bus_operand_B),       // Entrada del operando B
    .in_shift_amount(ext_ins_ID_EX_reg[10:6]),

    .out_alu_result (w_ALU_result)// Salida del bus de resultado
);

// --------------------------------------------- M ----------------------------------------------------------
//.MEMORY_SIZE(32) 
// BUS_ADDR_SIZE(5) = 32 bytes en memoria 
DataMemory #(.BUS_ADDR_SIZE(DATA_MEM_BUS_ADDR_SIZE))
data_memory (
    .clk(clk),                  // Clock
    .reset(reset),              // Reset

    .in_mem_read(m_ctrl_flags_EX_M_reg[2]),    // Flag de Lectura
    .in_mem_write(m_ctrl_flags_EX_M_reg[1:0]),  // Flag de Escritura
    .in_data_write(rt_val_EX_M_reg),                // Bus de Escritura
    .in_addr_data_read_write(pc_result_EX_M_reg[DATA_MEM_BUS_ADDR_SIZE-1:0]),            // Bus de direccionamiento
    .in_addr_data_debug_read(in_data_mem_debug_addr[DATA_MEM_BUS_ADDR_SIZE-1:0]),

    .out_data_read(w_bus_data_mem_read_M),                 // Bus de salida
    .out_data_debug_read(out_data_mem_debug_val)
);

//---------------------------------------------- SHORT CIRCUIT UNIT ----------------------------------------------
ShortCircuitUnit #() 
short_circuit_unit (
    //.clk (clk),
    .reset (reset),

    .in_addr_rs_reg_id(IF_ID_instruction_reg [25:21]),
    .in_addr_rt_reg_id(IF_ID_instruction_reg [20:16]),

    .in_addr_rs_reg_ex(rs_ID_EX_reg),
    .in_addr_rt_reg_ex(rt_ID_EX_reg),
    .in_addr_dest_reg_ex(w_reg_dest_addr_EX),
    .in_reg_write_flag_ex(wb_ctrl_flags_ID_EX_reg[1]),

    .in_reg_write_flag_m(wb_ctrl_flags_EX_M_reg[1]),
    .in_addr_dest_reg_m(reg_dest_addr_EX_M_reg),
    .in_mem_read_flag_m(m_ctrl_flags_EX_M_reg[2]),

    .in_addr_dest_reg_wb(reg_dest_addr_M_WB_reg),
    .in_reg_write_flag_wb(wb_ctrl_flags_M_WB_reg[1]),

    .out_advance_rs_beq_flag(w_advance_rs_val_flag),
    .out_advance_rt_beq_flag(w_advance_rt_val_flag),
    .out_selector_rs_to_advance_id(w_sel_advance_rs_val),
    .out_selector_rt_to_advance_id(w_sel_advance_rt_val),
    .out_selector_rs_to_advance_ex(w_sel_advance_op_a_val),
    .out_selector_rt_to_advance_ex(w_sel_advance_op_b_val)
);

//----------------------------------------CONTROL PRINCIPAL---------------------------------------
MainControl #() 
main_ctr (
    //.clk (clk),
    .reset (reset),

    .in_rs_rt_equal_flag (w_rs_rt_eq),
    .in_instruction (IF_ID_instruction_reg),

    .out_dest_rt_flag (w_sel_rt_dest_addr),
    .out_ctrl_flags (w_bus_main_ctrl_flags),
    .out_jump_type_selector (w_sel_jump_type)
);

//----------------------------------------- ASIGNACIONES -----------------------------------------
//---------------------- IF ----------------------
always @( posedge clk , posedge reset) 
begin
    if (reset) 
        PC_reg <= 0;        // PC va a 0 al reinicio
    else  begin
        if (~w_load_risk_flag && in_working_flag) begin
            case (w_sel_jump_type)
                `NO_JUMP:   PC_reg <= PC_reg + 4;
                `BRANCH :   PC_reg <= PC_IF_ID_reg + {w_ext_sign_inst_ID[29:0], 2'b0};
                `J_JUMP :   PC_reg <= {PC_IF_ID_reg[31:28], IF_ID_instruction_reg[25:0], 2'b00};
                `JR_JUMP:   PC_reg <= w_advance_rs_val_flag ? w_bus_advance_rs_val : w_bus_int_reg_A;
            endcase
        end
    end 
end

//-------------------- IF_ID ---------------------
always @(posedge clk, posedge reset) 
begin
    if (reset) begin 
        // Todos los registros van a 0 al reinicio
        PC_IF_ID_reg <= 0;
        IF_ID_instruction_reg <= 0;
    end else begin 
        // Carga de los registros
        if (~w_load_risk_flag && in_working_flag) begin
            PC_IF_ID_reg <= PC_reg + 4;
            IF_ID_instruction_reg <= w_intr_mem_data_read;
        end
    end 
end

//---------------------- ID ----------------------
assign w_bus_advance_rs_val =   (w_sel_advance_rs_val == 2'b00) ? w_bus_PC_result_EX :
                                (w_sel_advance_rs_val == 2'b01) ? w_bus_data_mem_read_M :
                                (w_sel_advance_rs_val == 2'b10) ? pc_result_EX_M_reg : 32'd0;

assign w_bus_advance_rt_val =   (w_sel_advance_rt_val == 2'b00) ? w_bus_PC_result_EX :
                                (w_sel_advance_rt_val == 2'b01) ? w_bus_data_mem_read_M :
                                (w_sel_advance_rt_val == 2'b10) ? pc_result_EX_M_reg : 32'd0;

assign w_bus_rs_val_to_compare = w_advance_rs_val_flag ? w_bus_advance_rs_val : w_bus_int_reg_A;
assign w_bus_rt_val_to_compare = w_advance_rt_val_flag ? w_bus_advance_rt_val : w_bus_int_reg_B;

assign w_rs_rt_eq = w_bus_rs_val_to_compare == w_bus_rt_val_to_compare;

assign w_addr_rt_ID = w_sel_rt_dest_addr ? 5'd31 : IF_ID_instruction_reg[20:16];

assign w_ext_sign_inst_ID = {{16{IF_ID_instruction_reg[15]}}, IF_ID_instruction_reg[15:0]};

//---------------------- ID_EX ----------------------
always @(posedge clk, posedge reset) 
begin
    if (reset) 
        begin 
            // Todos los registros van a 0 al reinicio
            wb_ctrl_flags_ID_EX_reg      <= 0;
            m_ctrl_flags_ID_EX_reg       <= 0;
            ex_ctrl_flags_ID_EX_reg      <= 0;
            pc_ret_ID_EX_reg  <= 0;            
            a_ID_EX_reg       <= 0;
            b_ID_EX_reg       <= 0;
            ext_ins_ID_EX_reg <= 0;
            rs_ID_EX_reg      <= 0;
            rt_ID_EX_reg      <= 0;
            rd_ID_EX_reg      <= 0;
        end 
    else 
        begin 
            if (in_working_flag) begin
            // Carga de los registros
                wb_ctrl_flags_ID_EX_reg      <= w_load_risk_flag ? 0 : w_bus_main_ctrl_flags [4:0];
                m_ctrl_flags_ID_EX_reg       <= w_load_risk_flag ? 0 : w_bus_main_ctrl_flags [7:5]; 
                ex_ctrl_flags_ID_EX_reg      <= w_load_risk_flag ? 0 : w_bus_main_ctrl_flags [13:8];

                pc_ret_ID_EX_reg  <= PC_IF_ID_reg + 4;
                
                a_ID_EX_reg       <= w_bus_int_reg_A;
                b_ID_EX_reg       <= w_bus_int_reg_B;

                ext_ins_ID_EX_reg <= w_ext_sign_inst_ID;

                rs_ID_EX_reg      <= IF_ID_instruction_reg [25:21];
                rt_ID_EX_reg      <= w_addr_rt_ID;
                rd_ID_EX_reg      <= IF_ID_instruction_reg [15:11];
            end
        end 
end

// ------------------ EX -------------------------
assign w_bus_operand_A = (w_sel_advance_op_a_val == 2'b00) ? a_ID_EX_reg :
                                (w_sel_advance_op_a_val == 2'b01) ? w_bus_int_reg_write_val_WB :
                                (w_sel_advance_op_a_val == 2'b10) ? pc_result_EX_M_reg : 32'd0;

assign w_bus_pre_operand_B = (w_sel_advance_op_b_val == 2'b00) ? b_ID_EX_reg :
                                (w_sel_advance_op_b_val == 2'b01) ? w_bus_int_reg_write_val_WB :
                                (w_sel_advance_op_b_val == 2'b10) ? pc_result_EX_M_reg : 32'd0;

assign w_bus_operand_B = ex_ctrl_flags_ID_EX_reg[3] ? ext_ins_ID_EX_reg : w_bus_pre_operand_B;

assign w_reg_dest_addr_EX = ex_ctrl_flags_ID_EX_reg[4] ? rd_ID_EX_reg : rt_ID_EX_reg;
assign w_bus_PC_result_EX = ex_ctrl_flags_ID_EX_reg[5] ? pc_ret_ID_EX_reg : w_ALU_result;

//---------------------- EX_M ----------------------
always @(posedge clk, posedge reset) 
begin
    if (reset)  begin 
        // Todos los registros van a 0 al reinicio
        wb_ctrl_flags_EX_M_reg  <= 0;
        m_ctrl_flags_EX_M_reg   <= 0;
        pc_result_EX_M_reg      <= 0;
        rt_val_EX_M_reg         <= 0;
        reg_dest_addr_EX_M_reg  <= 0;
    end  else  begin 
        if (in_working_flag) begin
            // Carga de los registros
            wb_ctrl_flags_EX_M_reg  <= wb_ctrl_flags_ID_EX_reg;
            m_ctrl_flags_EX_M_reg   <= m_ctrl_flags_ID_EX_reg;
            pc_result_EX_M_reg      <= w_bus_PC_result_EX;
            rt_val_EX_M_reg         <= w_bus_pre_operand_B;
            reg_dest_addr_EX_M_reg  <= w_reg_dest_addr_EX;
        end
    end 
end

//-------------------------------------------- M/WB ----------------------------------------------

always @(posedge clk, posedge reset) 
begin
    if (reset) begin 
        // Todos los registros van a 0 al reinicio
        wb_ctrl_flags_M_WB_reg  <= 0;
        data_M_WB_reg           <= 0;
        pc_result_M_WB_reg      <= 0;
        reg_dest_addr_M_WB_reg  <= 0;   
    end else begin 
    if (in_working_flag) begin
        // Carga de los registros
        wb_ctrl_flags_M_WB_reg  <= wb_ctrl_flags_EX_M_reg;
        data_M_WB_reg           <= w_bus_data_mem_read_M;
        pc_result_M_WB_reg      <= pc_result_EX_M_reg;
        reg_dest_addr_M_WB_reg  <= reg_dest_addr_EX_M_reg;
        end
    end 
end

//------------------- WB ---------------------
assign w_bus_data_to_write_WB = wb_ctrl_flags_M_WB_reg[0] ? pc_result_M_WB_reg : data_M_WB_reg;
assign w_bus_int_reg_write_val_WB = wb_ctrl_flags_M_WB_reg[4:2] == 3'b000 ? w_bus_data_to_write_WB :
                                    wb_ctrl_flags_M_WB_reg[4:2] == 3'b001 ? {{16{w_bus_data_to_write_WB[15]}}, w_bus_data_to_write_WB[15:0]} :
                                    wb_ctrl_flags_M_WB_reg[4:2] == 3'b010 ? {{24{w_bus_data_to_write_WB[7]}}, w_bus_data_to_write_WB[7:0]} :
                                    wb_ctrl_flags_M_WB_reg[4:2] == 3'b011 ? w_bus_data_to_write_WB[15:0] :
                                    wb_ctrl_flags_M_WB_reg[4:2] == 3'b100 ? w_bus_data_to_write_WB[7:0] : 32'd0;

//-------------------------------------- DETECTOR DE RIESGO --------------------------------------
assign w_load_risk_flag = (m_ctrl_flags_ID_EX_reg[2] && ((rt_ID_EX_reg == IF_ID_instruction_reg [20:16]) || (rt_ID_EX_reg == IF_ID_instruction_reg [25:21])));

assign out_PC_val = PC_reg;

endmodule