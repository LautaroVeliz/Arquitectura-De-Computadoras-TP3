`timescale 1ns / 1ps

`include "alu_ctr_codes.vh"

module ALU #(
    parameter DATA_BUS = 32,
    parameter CTR_BUS = 4
)
(
    //input   wire                        clk,
    input   wire                        reset,

    input   wire [DATA_BUS-1:0]         in_data_a,
    input   wire [DATA_BUS-1:0]         in_data_b,
    input   wire [CTR_BUS-1:0]          in_alu_ctrl,
    input   wire [4:0]                  in_shift_amount,

    output  wire [DATA_BUS-1:0]         out_alu_result
);

reg [DATA_BUS-1:0] alu_result_reg;

always @(*)
begin    
    // Ejecuta la instruccion enviada con los operandos dados
    if (reset) begin
        alu_result_reg = 0;
    end else begin
        case(in_alu_ctrl)
            `ADDU_OP : alu_result_reg = in_data_a + in_data_b;
            `AND_OP  : alu_result_reg = in_data_a & in_data_b;
            `NOR_OP  : alu_result_reg = ~(in_data_a | in_data_b);
            `OR_OP   : alu_result_reg = in_data_a | in_data_b;
            `SLL_OP  : alu_result_reg = in_data_b << in_shift_amount;
            `SLLV_OP : alu_result_reg = in_data_b << in_data_a[4:0];
            `SLT_OP  : alu_result_reg = (in_data_a < in_data_b) ? 1'b1 : 1'b0;
            `SRA_OP  : alu_result_reg = in_data_b >>> in_shift_amount;
            `SRAV_OP : alu_result_reg = in_data_b >>> in_data_a[4:0];
            `SRL_OP  : alu_result_reg = in_data_b >> in_shift_amount;
            `SRLV_OP : alu_result_reg = in_data_b >> in_data_a[4:0];
            `SUBU_OP : alu_result_reg = in_data_a - in_data_b;
            `XOR_OP  : alu_result_reg = in_data_a ^ in_data_b;
            `LUI_OP  : alu_result_reg = {in_data_b[15:0], 16'b0};
            default: alu_result_reg = {DATA_BUS{1'b0}};
        endcase
    end
end
    
assign out_alu_result = alu_result_reg;

endmodule