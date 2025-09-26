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

    output  wire out_operation_mode
);

    localparam [2 : 0] 
        BEGINNING               = 3'b000, 
        GET_INSTRUCTIONS_NUMBER = 3'b001,
        WRITE_INSTRUCTIONS      = 3'b010,
        WAIT_START              = 3'b011,
        START_PROCESOR          = 3'b100,
        SEND_INFO_1             = 3'b101,
        GOOD_BYE                = 3'b111;
    
    localparam [2 : 0]
        PREPARE_SEND_REGS   = 3'b000,
        PREPARE_SEND_MEM    = 3'b001,
        PREPARE_SEND_PC     = 3'b010,
        RESET_TRANFERS        = 3'b011,
        SEND_FINISH_FLAG    = 3'b100,
        SEND_DATA           = 3'b101;
        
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
            BEGINNING: if (rx_done) state_next = GET_INSTRUCTIONS_NUMBER;

            GET_INSTRUCTIONS_NUMBER:
            begin
                if (rx_done) begin
                    inst_counter_next [INST_MEM_BUS_ADDR_SIZE - 3:0] = rd_data[INST_MEM_BUS_ADDR_SIZE - 3:0];
                    state_next = WRITE_INSTRUCTIONS;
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

            WAIT_START:
            begin
                if (rx_done) begin
                    operation_mode_next = rd_data[0];
                    state_next = rd_data[0] == 1'b1 ? START_PROCESOR : SEND_INFO_1;
                    working_flag_next = rd_data[0] == 1'b1 ? 1'b1 : 1'b0;
                end
            end
            
            START_PROCESOR:
            begin
                tx_start_next = 1'b0;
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
                    PREPARE_SEND_REGS: //load regs
                    begin
                        if (reg_counter > 6'd32) begin
                            sel_info_next = PREPARE_SEND_MEM;
                        end else begin 
                            sel_info_next = SEND_DATA;
                            addr_reg_bank_read_next = reg_counter;
                            tx_data_next = in_reg_bank_val_read;
                            tx_start_next = 1'b1;
                            reg_counter_next = reg_counter + 1'b1;
                        end
                    end

                    PREPARE_SEND_MEM: //load mems
                    begin
                        if (mem_data_counter > {1'b1, {(DATA_MEM_BUS_ADDR_SIZE - 2){1'b0}}}) begin
                            sel_info_next = PREPARE_SEND_PC;
                        end else begin 
                            sel_info_next = SEND_DATA;
                            tx_start_next = 1'b1;
                            addr_data_mem_read_next = mem_data_counter * 4;
                            tx_data_next = in_data_mem_read;
                            mem_data_counter_next = mem_data_counter + 1'b1; 
                        end
                    end

                    PREPARE_SEND_PC: // Pc val
                    begin
                        if (sel_info_prev == SEND_DATA) begin
                            sel_info_next = SEND_FINISH_FLAG;
                        end else begin 
                            tx_data_next = in_current_PC_val;
                            tx_start_next = 1'b1;
                            sel_info_next = SEND_DATA;
                        end
                    end

                    SEND_FINISH_FLAG:
                    begin
                        // Send continue or finished falg to uart
                        tx_data_next = finish_process_flag_reg ? 32'h000000FF : 32'h00000000;
                        tx_start_next = 1'b1;
                        sel_info_next = RESET_TRANFERS;
                        state_next = finish_process_flag_reg ? GOOD_BYE : SEND_INFO_1;
                    end

                    RESET_TRANFERS:begin //End transfers
                        tx_start_next = 1'b0;
                        reg_counter_next = 5'd0;
                        mem_data_counter_next = {(DATA_MEM_BUS_ADDR_SIZE-1){1'b0}};
                        if (rx_done) begin
                            sel_info_next = PREPARE_SEND_REGS;
                            working_flag_next = ~finish_process_flag_reg;
                            state_next = finish_process_flag_reg ? GOOD_BYE : START_PROCESOR; // Send PC Val y salir
                        end
                    end

                    SEND_DATA: // tranfer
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

            //GOOD_BYE: state_next = GOOD_BYE;
            GOOD_BYE: begin
                state_next = GOOD_BYE;
                tx_start_next = 1'b0;
            end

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

    assign out_operation_mode = operation_mode_reg;

endmodule