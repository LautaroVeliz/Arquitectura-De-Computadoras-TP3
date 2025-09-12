`timescale 1ns / 1ps

module DebugUnit#(
    parameter DATA_MEM_BUS_ADDR_SIZE = 5,
    parameter INST_MEM_BUS_ADDR_SIZE = 9
)
(   
    input   wire        clk, reset,

    input   wire [31:0] in_current_PC_val,
    input   wire [31:0] in_reg_bank_val_read,
    input   wire [31:0] in_data_mem_read,

    input   wire        tx_done,
    input   wire        rx_done,
    input   wire [7:0]  rd_data,

    output  wire        out_working_flag,
    output  wire        out_write_inst_mem_flag,
    output  wire [31:0] out_write_inst_mem_bus,  
    output  wire [INST_MEM_BUS_ADDR_SIZE-1:0] out_write_inst_mem_addr,
    output  wire [4:0]  out_addr_reg_bank_read,
    output  wire [DATA_MEM_BUS_ADDR_SIZE-1:0] out_addr_data_mem_read,

    output  wire [7:0] tx_data, 
    output  wire tx_start,
    output  wire [2:0] out_state,

    output  wire [4:0] out_inst_count,
    output  wire [4:0] out_inst_ptr
);

    localparam [2 : 0] 
        BEGINNING               = 3'b000, 
        GET_INSTRUCTIONS_NUMBER = 3'b001,
        WRITE_INSTRUCTIONS      = 3'b010,
        WAIT_START              = 3'b011,
        START_PROCESOR          = 3'b100,
        SEND_INFO_1             = 3'b101,
        GOOD_BYE                = 3'b111;
    
        
    // state_reg y state_next: estados actual y siguiente de la maquina de estado
    reg [2:0]   state_reg, state_next;
    assign out_state = state_reg; //SIM

    reg         working_flag_reg, working_flag_next;

    // Escritura de memoria de instrucciones
    reg         write_inst_mem_flag_reg, write_inst_mem_flag_next;
    reg [31:0]  write_inst_mem_bus_reg, write_inst_mem_bus_next;
    reg [INST_MEM_BUS_ADDR_SIZE-1:0] write_inst_mem_addr_reg, write_inst_mem_addr_next;

    // Lectura de banco de registros y memoria de datos
    reg [4:0]   addr_reg_bank_read_reg, addr_reg_bank_read_next;
    reg [DATA_MEM_BUS_ADDR_SIZE-1:0] addr_data_mem_read_reg, addr_data_mem_read_next;

    reg operation_mode_reg, operation_mode_next;
    reg finish_process_flag_reg, finish_process_flag_next;

    // Escribir memoria
    reg [INST_MEM_BUS_ADDR_SIZE - 3:0]  inst_ptr, inst_ptr_next;
    reg [1:0] read_counter, read_counter_next;
    reg [INST_MEM_BUS_ADDR_SIZE - 3:0]  inst_counter, inst_counter_next;

    // Enviar info
    reg [2:0] sel_info, sel_info_next, sel_info_prev; // Regs o mem data

    reg [5:0] reg_counter, reg_counter_next; 
    reg [DATA_MEM_BUS_ADDR_SIZE - 2:0] mem_data_counter, mem_data_counter_next;

    reg [31:0]  tx_data_reg, tx_data_next;
    reg         tx_start_reg, tx_start_next;

    reg [1:0]   tx_data_shift_counter, tx_data_shift_counter_next;


// FSMD state & data registers 
    always @( posedge clk )
    begin
        if (reset) begin 
            state_reg <= BEGINNING;

            working_flag_reg <= 1'b0;
            write_inst_mem_flag_reg <= 1'b0;
            write_inst_mem_bus_reg <= 31'b0;
            write_inst_mem_addr_reg <= 31'b0;
            addr_reg_bank_read_reg <= 5'b0;
            addr_data_mem_read_reg <= 31'b0;

            inst_ptr <= 0;
            read_counter <= 2'b00;
            inst_counter <= 0;

            sel_info <= 0;
            sel_info_prev <= 0;
            reg_counter <= 0;
            mem_data_counter <= 0;

            tx_data_reg <= 0;
            tx_start_reg <= 0;
            tx_data_shift_counter <= 0;
            operation_mode_reg <= 0;
            finish_process_flag_reg <= 0;

        end else begin 
            state_reg <= state_next; 
            sel_info_prev <= (sel_info == sel_info_next) ? sel_info_prev : sel_info; 

            working_flag_reg <= working_flag_next;

            write_inst_mem_flag_reg <= write_inst_mem_flag_next;
            write_inst_mem_bus_reg <= write_inst_mem_bus_next;
            write_inst_mem_addr_reg <= write_inst_mem_addr_next;
            addr_reg_bank_read_reg <= addr_reg_bank_read_next;
            addr_data_mem_read_reg <= addr_data_mem_read_next;

            inst_ptr <= inst_ptr_next;
            read_counter <= read_counter_next;
            inst_counter <= inst_counter_next;

            sel_info <= sel_info_next;
            reg_counter <= reg_counter_next;
            mem_data_counter <= mem_data_counter_next;

            tx_data_reg <= tx_data_next;
            tx_start_reg <= tx_start_next;
            tx_data_shift_counter <= tx_data_shift_counter_next;
            operation_mode_reg <= operation_mode_next;
            finish_process_flag_reg <= finish_process_flag_next;
        end 
    end
            
// FSMD next-state logic
    always @* 
    begin 
        state_next = state_reg; 

        working_flag_next = working_flag_reg;
        write_inst_mem_flag_next = write_inst_mem_flag_reg;
        write_inst_mem_bus_next = write_inst_mem_bus_reg;
        write_inst_mem_addr_next = write_inst_mem_addr_reg;
        addr_reg_bank_read_next = addr_reg_bank_read_reg;
        addr_data_mem_read_next = addr_data_mem_read_reg;
        
        inst_ptr_next = inst_ptr;
        read_counter_next = read_counter;
        inst_counter_next = inst_counter;

        sel_info_next = sel_info;
        reg_counter_next = reg_counter;
        mem_data_counter_next = mem_data_counter;
        tx_data_next = tx_data_reg;
        tx_start_next = tx_start_reg;
        tx_data_shift_counter_next = tx_data_shift_counter;
        operation_mode_next = operation_mode_reg;

        finish_process_flag_next = finish_process_flag_reg;
        
        case (state_reg) 
            //BEGINNING:
            //begin
            //    if (rx_done) begin
            //        state_next = WRITE_INSTRUCTIONS;
            //        write_inst_mem_flag_next = 1'b1;
            //    end
            //end

            BEGINNING: if (rx_done) state_next = GET_INSTRUCTIONS_NUMBER;

            GET_INSTRUCTIONS_NUMBER:
            begin
                if (rx_done) begin
                    // inst_counter_next = inst_counter << (8 * read_counter);
                    inst_counter_next [INST_MEM_BUS_ADDR_SIZE - 3:0] = rd_data[INST_MEM_BUS_ADDR_SIZE - 3:0];
                    // if (read_counter == 2'b11) begin
                    state_next = WRITE_INSTRUCTIONS;
                    // end
                    // read_counter_next = read_counter + 2'b01;
                end
            end
            
            WRITE_INSTRUCTIONS:
            begin
                write_inst_mem_flag_next = 1'b0;
                if (inst_ptr == inst_counter) begin
                    state_next = WAIT_START;
                end
                if (rx_done) begin
                    write_inst_mem_bus_next = write_inst_mem_bus_reg << 8;
                    write_inst_mem_bus_next [7:0] = rd_data;
                    if (read_counter == 2'b11) begin
                        write_inst_mem_flag_next = 1'b1;
                        write_inst_mem_addr_next = inst_ptr * 4;
                        inst_ptr_next = inst_ptr + 1 ;
                    end
                    read_counter_next = read_counter + 2'b01;
                end
            end

            // begin
            //     write_inst_mem_addr_next = inst_ptr * 4;
            //     case (inst_ptr)
            //         6'd0: write_inst_mem_bus_next = 32'b00100000000010000000000000001010;
            //         6'd1: write_inst_mem_bus_next = 32'b00100000000010010000000000010100;
            //         6'd2: write_inst_mem_bus_next = 32'b00100000000010100000000000011110;
            //         6'd3: write_inst_mem_bus_next = 32'b00111100000010111010101111001101;
            //         6'd4: write_inst_mem_bus_next = 32'b00100000000011000000000001100100;
            //         6'd5: write_inst_mem_bus_next = 32'b10101111101011000000000000000000;
            //         6'd6: write_inst_mem_bus_next = 32'b10000011101011010000000000000000;
            //         6'd7: write_inst_mem_bus_next = 32'b00000001101010010111000000100001;
            //         6'd8: write_inst_mem_bus_next = 32'b00000001000010010111100000100100;
            //         6'd9: write_inst_mem_bus_next = 32'b00000001000010011100000000100101;
            //         6'd10: write_inst_mem_bus_next = 32'b00000011000011101100100000100110;
            //         6'd11: write_inst_mem_bus_next = 32'b00000001110110011000000000100111;
            //         6'd12: write_inst_mem_bus_next = 32'b10100111101011100000000000000100;
            //         6'd13: write_inst_mem_bus_next = 32'b10000111101100010000000000000100;
            //         6'd14: write_inst_mem_bus_next = 32'b00000010001010101001000000101010;
            //         6'd15: write_inst_mem_bus_next = 32'b00000000000010001001100010000000;
            //         6'd16: write_inst_mem_bus_next = 32'b00000000000100111010000001000010;
            //         6'd17: write_inst_mem_bus_next = 32'b00000000000010101010100001000011;
            //         6'd18: write_inst_mem_bus_next = 32'b00000001000101011011000000000100;
            //         6'd19: write_inst_mem_bus_next = 32'b00000001000101101011100000000110;
            //         6'd20: write_inst_mem_bus_next = 32'b00000001001101011000000000000111;
            //         6'd21: write_inst_mem_bus_next = 32'b00110111000100000000000000001111;
            //         6'd22: write_inst_mem_bus_next = 32'b10101111101100000000000000001000;
            //         6'd23: write_inst_mem_bus_next = 32'b10001111101100000000000000001000;
            //         6'd24: write_inst_mem_bus_next = 32'b00111010000100010000000011111111;
            //         6'd25: write_inst_mem_bus_next = 32'b00100000000010000000000000000011;
            //         6'd26: write_inst_mem_bus_next = 32'b00100000000010110000000000001110;
            //         6'd27: write_inst_mem_bus_next = 32'b00100001000010001111111111111111;
            //         6'd28: write_inst_mem_bus_next = 32'b00010001000000000000000000000010;
            //         6'd29: write_inst_mem_bus_next = 32'b00100001001010010000000000000001;
            //         6'd30: write_inst_mem_bus_next = 32'b00001000000000000000000000011010;
            //         6'd31: write_inst_mem_bus_next = 32'b00000001010010110101000000100011;
            //         6'd32: write_inst_mem_bus_next = 32'b00100000000010110000000000000010;
            //         6'd33: write_inst_mem_bus_next = 32'b00100001011010111111111111111111;
            //         6'd34: write_inst_mem_bus_next = 32'b00010101011000001111111111111110;
            //         6'd35: write_inst_mem_bus_next = 32'b00100001100011000000000000000001;
            //         6'd36: write_inst_mem_bus_next = 32'b10010011101011010000000000000000;
            //         6'd37: write_inst_mem_bus_next = 32'b00100001101011100000000000110010;
            //         6'd38: write_inst_mem_bus_next = 32'b10010111101011110000000000000100;
            //         6'd39: write_inst_mem_bus_next = 32'b00000001111011101100000000100011;
            //         6'd40: write_inst_mem_bus_next = 32'b10011111101110010000000000001000;
            //         6'd41: write_inst_mem_bus_next = 32'b00101011001100000000000000110010;
            //         6'd42: write_inst_mem_bus_next = 32'b00001100000000000000000000101110;
            //         6'd43: write_inst_mem_bus_next = 32'b00100010001100010000000000000001;
            //         6'd44: write_inst_mem_bus_next = 32'b00001000000000000000000000111111;
            //         6'd45: write_inst_mem_bus_next = 32'b00100010010100100000000000000001;
            //         6'd46: write_inst_mem_bus_next = 32'b00100011111110010000000000000000;
            //         6'd47: write_inst_mem_bus_next = 32'b00100001000010000000000000000101;
            //         6'd48: write_inst_mem_bus_next = 32'b00001100000000000000000000110101;
            //         6'd49: write_inst_mem_bus_next = 32'b00100001001010010000000000000010;
            //         6'd50: write_inst_mem_bus_next = 32'b00100011001111110000000000000000;
            //         6'd51: write_inst_mem_bus_next = 32'b00000011111000000000000000001000;
            //         6'd52: write_inst_mem_bus_next = 32'b00100001010010100000000000000010;
            //         6'd53: write_inst_mem_bus_next = 32'b10100111101110000000000000001010;
            //         6'd54: write_inst_mem_bus_next = 32'b10100111101100110000000000001101;
            //         6'd55: write_inst_mem_bus_next = 32'b00100001011010110000000000001010;
            //         6'd56: write_inst_mem_bus_next = 32'b00000011111000000000000000001000;
            //         6'd57: write_inst_mem_bus_next = 32'b00100001100011000000000000000010;
            //         6'd58: write_inst_mem_bus_next = 32'b00100000000111110000000001100100;
            //         6'd59: write_inst_mem_bus_next = 32'b00000011111000001100100000001001;
            //         6'd60: write_inst_mem_bus_next = 32'b00100001101011010000000000000001;
            //         6'd61: write_inst_mem_bus_next = 32'b00000011111000000000000000001000;
            //         6'd62: write_inst_mem_bus_next = 32'b00100001110011100000000000000001;
            //         default: begin 
            //             write_inst_mem_flag_next = 1'b0;
            //             //if (rx_done) 
            //             state_next = WAIT_START;
            //         end
            //     endcase
            //     if (inst_ptr < 6'd63) inst_ptr_next = inst_ptr + 1;
            // end

            WAIT_START:
            begin
                if (rx_done) begin
                    operation_mode_next = rd_data[0];
                    state_next = START_PROCESOR;
                    working_flag_next = 1'b1;
                    // if (operation_mode_reg != rd_data[0]) begin
                    //     operation_mode_next = rd_data[0];
                    // end else begin
                    //     state_next = START_PROCESOR;
                    //     working_flag_next = 1'b1;
                    // end
                end
            end
            
            START_PROCESOR:
            begin
                if (working_flag_reg == 1) begin
                    working_flag_next = operation_mode_reg; //1: Continue;; 0: Step by step
                    state_next = operation_mode_reg ? START_PROCESOR : SEND_INFO_1;

                    if (in_current_PC_val >= (write_inst_mem_addr_reg + 32'd12)) begin
                        working_flag_next = 1'b0;
                        state_next = SEND_INFO_1;
                        finish_process_flag_next = 1'b1;
                    end
                end
            end
            
            SEND_INFO_1:
            begin
                case(sel_info)
                    3'b000: //load regs
                    begin
                        if (reg_counter > 6'd32) begin
                            sel_info_next = 3'b001;
                        end else begin 
                            sel_info_next = 3'b111;
                            addr_reg_bank_read_next = reg_counter;
                            tx_data_next = in_reg_bank_val_read;
                            tx_start_next = 1'b1;
                            reg_counter_next = reg_counter + 1'b1;
                        end
                    end

                    3'b001: //load mems
                    begin
                        if (mem_data_counter > {1'b1, {(DATA_MEM_BUS_ADDR_SIZE - 2){1'b0}}}) begin
                            sel_info_next = 3'b010;
                        end else begin 
                            sel_info_next = 3'b111;
                            tx_start_next = 1'b1;
                            addr_data_mem_read_next = mem_data_counter * 4;
                            tx_data_next = in_data_mem_read;
                            mem_data_counter_next = mem_data_counter + 1'b1; 
                        end
                    end

                    3'b010: // Pc val
                    begin
                        if (sel_info_prev == 3'b111) begin
                            sel_info_next = 3'b011;
                        end else begin 
                            tx_data_next = in_current_PC_val;
                            tx_start_next = 1'b1;
                            sel_info_next = 3'b111;
                        end
                    end

                    3'b011:begin
                        reg_counter_next = 5'd0;
                        mem_data_counter_next = {(DATA_MEM_BUS_ADDR_SIZE-1){1'b0}};
                        sel_info_next = 2'b000;

                        working_flag_next = ~finish_process_flag_reg;

                        state_next = finish_process_flag_reg ? GOOD_BYE : START_PROCESOR; // Send PC Val y salir
                    end

                    3'b111: // tranfer
                    begin
                        tx_start_next = 1'b0;
                        if (tx_done) begin 
                            tx_data_next = tx_data_reg >> 8;
                            if (tx_data_shift_counter == 2'b11 ) begin
                                sel_info_next = sel_info_prev;
                                tx_data_shift_counter_next = 2'b00;
                            end else begin
                                tx_start_next = 1'b1;
                                tx_data_shift_counter_next = tx_data_shift_counter + 2'b01;
                            end
                        end
                    end
                endcase    
            end

            GOOD_BYE: state_next = GOOD_BYE;

        endcase 
    end
        
    assign out_working_flag = working_flag_reg;
    assign out_write_inst_mem_flag = write_inst_mem_flag_reg;
    assign out_write_inst_mem_bus = write_inst_mem_bus_reg;
    assign out_write_inst_mem_addr = write_inst_mem_addr_reg;
    assign out_addr_reg_bank_read = addr_reg_bank_read_reg;
    assign out_addr_data_mem_read = addr_data_mem_read_reg;

    assign tx_start = tx_start_reg;
    assign tx_data = tx_data_reg[7:0];

    assign out_inst_count = inst_counter;
    assign out_inst_ptr = inst_ptr;

endmodule