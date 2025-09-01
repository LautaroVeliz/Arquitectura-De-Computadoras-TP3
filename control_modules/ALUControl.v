`timescale 1ns / 1ps

`include "alu_ctr_codes.vh"
`include "alu_op_types.vh"
`include "arithmetical_logical_func_codes.vh"

module ALUControl#(
    parameter CTR_BUS = 4
)
(
    //input   wire        clk,
    input   wire        reset,

    input   wire [2:0]  in_alu_op_type,     // Codigo de tipo de operación
    input   wire [5:0]  in_function_code,   // Codigo de funcion de instrucciones arimetico logicas

    output  wire [CTR_BUS-1:0]  out_alu_ctrl_code // Codigo de control para la ALU
);

reg [CTR_BUS-1:0] alu_ctrl_code_reg;

always @(*)
begin
    if (reset) begin
        alu_ctrl_code_reg = 0;
    end else begin
        case(in_alu_op_type)
        `ADD : alu_ctrl_code_reg = `ADDU_OP;
        `LS  : alu_ctrl_code_reg = `SLT_OP;
        `XOR : alu_ctrl_code_reg = `XOR_OP;
        `OR  : alu_ctrl_code_reg = `OR_OP;
        `LUI : alu_ctrl_code_reg = `LUI_OP;
        `AL  : begin
            case(in_function_code)
                `ADDU_FUNC : alu_ctrl_code_reg = `ADDU_OP;
                `AND_FUNC  : alu_ctrl_code_reg = `AND_OP;
                `NOR_FUNC  : alu_ctrl_code_reg = `NOR_OP;
                `OR_FUNC   : alu_ctrl_code_reg = `OR_OP;
                `SLL_FUNC  : alu_ctrl_code_reg = `SLL_OP;
                `SLLV_FUNC : alu_ctrl_code_reg = `SLLV_OP;
                `SLT_FUNC  : alu_ctrl_code_reg = `SLT_OP;
                `SRA_FUNC  : alu_ctrl_code_reg = `SRA_OP;
                `SRAV_FUNC : alu_ctrl_code_reg = `SRAV_OP;
                `SRL_FUNC  : alu_ctrl_code_reg = `SRL_OP;
                `SRLV_FUNC : alu_ctrl_code_reg = `SRLV_OP;
                `SUBU_FUNC : alu_ctrl_code_reg = `SUBU_OP;
                `XOR_FUNC  : alu_ctrl_code_reg = `XOR_OP;
                default : alu_ctrl_code_reg = 0;
            endcase
        end
        default : alu_ctrl_code_reg = 0;
        endcase
    end
end

assign out_alu_ctrl_code = alu_ctrl_code_reg;

endmodule