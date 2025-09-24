`timescale 1ns / 1ps

module Interface#(
    parameter DATA_MEM_BUS_ADDR_SIZE = 5,
    parameter INST_MEM_BUS_ADDR_SIZE = 9
)
(   
    input   wire        clk, reset, rx,
    output  wire [2:0] out_state,
    output  wire tx,
    output  wire [8:0] out_pc_low,

    output  wire out_op_mode,
    output  wire out_work_flag
);

wire [31:0] PC_val_out_mips;
wire [31:0] reg_bank_debug_val;
wire [31:0] data_mem_debug_val;
wire working_flag;
wire inst_mem_write_flag;
wire [31:0] inst_mem_write_inst_bus;
wire [INST_MEM_BUS_ADDR_SIZE-1:0] inst_mem_write_addr;
wire [4:0] reg_bank_debug_addr;
wire [DATA_MEM_BUS_ADDR_SIZE-1:0] data_mem_debug_addr;

// 25MHz clock
wire w_clk_25;
wire locked;
wire rst;
assign rst = reset | ~locked;

wire rx_done,tx_done;
wire [7:0] rd_data,tx_data;

clk_wiz_25MHZ clk_25(
    .clk_in1(clk),
    .reset(reset),
    .clk_out1(w_clk_25),
    .locked(locked)
);

Processor #()
mips (
    .clk(w_clk_25),
    .reset(rst),

    .in_working_flag(working_flag),
    .in_inst_mem_write_addr(inst_mem_write_addr),
    .in_inst_mem_write_inst_bus(inst_mem_write_inst_bus),
    .in_inst_mem_write_flag(inst_mem_write_flag),
    .in_reg_bank_debug_addr(reg_bank_debug_addr),
    .in_data_mem_debug_addr(data_mem_debug_addr),

    .out_PC_val(PC_val_out_mips),
    .out_reg_bank_debug_val(reg_bank_debug_val),
    .out_data_mem_debug_val(data_mem_debug_val)
);

DebugUnit #()
debug_unit (
    .clk(w_clk_25),
    .reset(rst),

    .in_current_PC_val(PC_val_out_mips),
    .in_reg_bank_val_read(reg_bank_debug_val),
    .in_data_mem_read(data_mem_debug_val),
    .rx_done(rx_done),
    .tx_done(tx_done),
    .rd_data(rd_data),

    .out_working_flag(working_flag),
    .out_write_inst_mem_flag(inst_mem_write_flag),
    .out_write_inst_mem_bus(inst_mem_write_inst_bus),
    .out_write_inst_mem_addr(inst_mem_write_addr),
    .out_addr_reg_bank_read(reg_bank_debug_addr),
    .out_addr_data_mem_read(data_mem_debug_addr),
    .tx_data(tx_data), 
    .tx_start(tx_start),
    .out_state(out_state),
    .out_operation_mode(out_op_mode)
);

uart#(.DVSR(82), .DVSR_BIT(7))
local_uart(
    .clk(w_clk_25),
    .reset(rst),
    .rx(rx),
    .tx_start(tx_start), 
    .tx_data(tx_data), 

    .tx_done(tx_done), 
    .rx_done(rx_done), 
    .tx(tx), 
    .rd_data(rd_data)
);

assign out_pc_low = PC_val_out_mips[8:0];
assign out_work_flag = working_flag;

endmodule
