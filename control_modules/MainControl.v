`timescale 1ns / 1ps

`include "mips_instructions_opcode.vh"
`include "arithmetical_logical_func_codes.vh"

module MainControl
(
    //input   wire        clk,        // Clock
    input   wire        reset,      // Reset

    input   wire        in_rs_rt_equal_flag,   // rs == rt ? 1: si son iguales, 0: si no lo son
    input   wire [31:0] in_instruction,         // Instruccion a ejecutar
    
    output  wire        out_dest_rt_flag,     // Valor de la direccion del registro rt, 31 en caso de JAL
    output  wire [13:0] out_ctrl_flags,  // Flags de la unidad de control principal para las siguientes estapas
    output  wire [1:0]  out_jump_type_selector    // Selector de tipo de salto
);

reg        dest_rt_flag_reg;
reg [13:0] ctrl_flags_reg;
reg [1:0]  jump_type_selector_reg;

always @(*) 
begin
    if (reset) begin
        dest_rt_flag_reg        = 1'b0;
        ctrl_flags_reg          = 14'd0;
        jump_type_selector_reg  = 2'b00;
    end else begin
        dest_rt_flag_reg        = 1'b0;
        ctrl_flags_reg          = 14'd0;
        jump_type_selector_reg  = 2'b00;

        if (in_instruction != 32'd0) begin
            case(in_instruction[31:26])
                `MIPS_AL: begin
                    case(in_instruction[5:0])
                    `ADDU_FUNC, `AND_FUNC, `NOR_FUNC, `OR_FUNC, `SLLV_FUNC, `SLT_FUNC, `SRAV_FUNC, `SRLV_FUNC, `SUBU_FUNC, `XOR_FUNC,
                    `SLL_FUNC, `SRA_FUNC, `SRL_FUNC : ctrl_flags_reg  = 14'b01001000000011;
                    `JR_FUNC    :
                    begin
                        ctrl_flags_reg   = 14'd0;
                        jump_type_selector_reg    = 2'b11;
                    end
                    `JALR_FUNC  :
                    begin
                        ctrl_flags_reg   = 14'b10000000000011;
                        jump_type_selector_reg    = 2'b11;
                    end
                    default: ctrl_flags_reg   = 14'd0;
                    endcase
                end
                `MIPS_J     :
                begin
                    ctrl_flags_reg   = 14'd0;
                    jump_type_selector_reg    = 2'b10;
                end
                `MIPS_JAL   :
                begin
                    dest_rt_flag_reg      = 1'b1;
                    ctrl_flags_reg   = 14'b10000000000011;
                    jump_type_selector_reg    = 2'b10;
                end
                `MIPS_BEQ   : 
                begin
                    ctrl_flags_reg   = 14'd0;
                    jump_type_selector_reg    = in_rs_rt_equal_flag ? 2'b01 : 2'b00;
                end
                `MIPS_BNE   : 
                begin
                    ctrl_flags_reg   = 14'd0;
                    jump_type_selector_reg    = in_rs_rt_equal_flag ? 2'b00 : 2'b01;
                end
                `MIPS_ADDI  : ctrl_flags_reg   = 14'b00111100000011;
                `MIPS_SLTI  : ctrl_flags_reg   = 14'b00111000000011;
                `MIPS_ORI   : ctrl_flags_reg   = 14'b00110000000011;
                `MIPS_XORI  : ctrl_flags_reg   = 14'b00110100000011;
                `MIPS_LUI   : ctrl_flags_reg   = 14'b00101100000011;
                `MIPS_LB    : ctrl_flags_reg   = 14'b00111110001010;
                `MIPS_LH    : ctrl_flags_reg   = 14'b00111110000110;
                `MIPS_LBU   : ctrl_flags_reg   = 14'b00111110010010;
                `MIPS_LHU   : ctrl_flags_reg   = 14'b00111110001110;
                `MIPS_SB    : ctrl_flags_reg   = 14'b00111100100000;
                `MIPS_SH    : ctrl_flags_reg   = 14'b00111101000000;
                `MIPS_SW    : ctrl_flags_reg   = 14'b00111101100000;
                `MIPS_LW, `MIPS_LWU : ctrl_flags_reg   = 14'b00111110000010;
                default: ctrl_flags_reg   = 14'd0;
            endcase
        end
    end
end

assign out_dest_rt_flag         = dest_rt_flag_reg;
assign out_ctrl_flags           = ctrl_flags_reg;
assign out_jump_type_selector   = jump_type_selector_reg;

endmodule