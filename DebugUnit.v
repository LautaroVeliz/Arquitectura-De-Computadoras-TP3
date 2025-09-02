`timescale 1ns / 1ps

module DebugUnit#(
    parameter DATA_MEM_BUS_ADDR_SIZE = 5,
    parameter INST_MEM_BUS_ADDR_SIZE = 9
)
(   
    input   wire        clk, reset,

    input   wire        rx,
    input   wire [31:0] in_current_PC_val,
    input   wire [31:0] in_reg_bank_val_read,
    input   wire [31:0] in_data_mem_read,

    output  wire        out_working_flag,
    output  wire        out_write_inst_mem_flag,
    output  wire [31:0] out_write_inst_mem_bus,  
    output  wire [INST_MEM_BUS_ADDR_SIZE-1:0] out_write_inst_mem_addr,
    output  wire [4:0]  out_addr_reg_bank_read,
    output  wire [DATA_MEM_BUS_ADDR_SIZE-1:0] out_addr_data_mem_read,
    output  wire tx,
    // Borrar
    // output  wire [31:0] tx, // Debe ser un bit
    output  wire [2:0] out_state
);

    localparam [2 : 0] 
        BEGINNING           = 3'b000, 
        WRITE_INSTRUCTIONS  = 3'b001,
        WAIT_START          = 3'b010,
        START_PROCESOR      = 3'b011,
        SEND_INFO_1         = 3'b100,
        EXECT_INSTRUCTION   = 3'b101,
        SEND_INFO_2         = 3'b110,
        GOOD_BYE            = 3'b111;
    
        
    // state_reg y state_next: estados actual y siguiente de la maquina de estado
    reg [2:0]   state_reg, state_next;
    reg [31:0]  tx_reg, tx_next;
    
    assign out_state = state_reg;

    reg         working_flag_reg, working_flag_next;
    reg         write_inst_mem_flag_reg, write_inst_mem_flag_next;
    reg [31:0]  write_inst_mem_bus_reg, write_inst_mem_bus_next;
    reg [INST_MEM_BUS_ADDR_SIZE-1:0]  write_inst_mem_addr_reg, write_inst_mem_addr_next;
    reg [4:0]   addr_reg_bank_read_reg, addr_reg_bank_read_next;
    reg [DATA_MEM_BUS_ADDR_SIZE-1:0]  addr_data_mem_read_reg, addr_data_mem_read_next;

    reg [INST_MEM_BUS_ADDR_SIZE - 3:0]  counter, counter_next; //SIM 

    // Enviar info
    reg [1:0] sel_info, sel_info_next;
    reg [5:0] reg_counter, reg_counter_next; 
    reg [DATA_MEM_BUS_ADDR_SIZE - 3:0] mem_data_counter, mem_data_counter_next;

    //************************************************
    //********** DEBOUNCER Y CONTROL DE BOTÓN *******
    //************************************************
    
    // Parámetros del debouncer (para 100MHz clock)
    localparam DEBOUNCE_COUNT = 20'd10; // ~10ms de debounce
    
    // Registros para el debouncer
    reg [19:0] debounce_counter;
    reg rx_sync1, rx_sync2;      // Sincronización de entrada
    reg rx_debounced;            // Señal debounced
    reg rx_prev;                 // Estado anterior para detección de flancos
    wire rx_pulse;               // Pulso de un ciclo de reloj
    
    // Detección de flanco positivo DESPUÉS del debounce
    assign rx_pulse = rx_debounced & ~rx_prev;
    
    //************************************************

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

            counter <= 6'b0;
            sel_info <= 0;
            reg_counter <= 0;
            mem_data_counter <= 0;

            tx_reg <= 0;
            
            //************************************************
            //******* INICIALIZACIÓN DEL DEBOUNCER **********
            //************************************************
            rx_sync1 <= 1'b0;
            rx_sync2 <= 1'b0;
            rx_debounced <= 1'b0;
            rx_prev <= 1'b0;
            debounce_counter <= 20'b0;
            //************************************************
        end else begin 
            state_reg <= state_next; 

            working_flag_reg <= working_flag_next;

            write_inst_mem_flag_reg <= write_inst_mem_flag_next;
            write_inst_mem_bus_reg <= write_inst_mem_bus_next;
            write_inst_mem_addr_reg <= write_inst_mem_addr_next;
            addr_reg_bank_read_reg <= addr_reg_bank_read_next;
            addr_data_mem_read_reg <= addr_data_mem_read_next;

            counter <= counter_next;
            sel_info <= sel_info_next;
            reg_counter <= reg_counter_next;
            mem_data_counter <= mem_data_counter_next;

            tx_reg <= tx_next;
            
            //************************************************
            //********* ACTUALIZACIÓN DEL DEBOUNCER *********
            //************************************************
            
            // Paso 1: Sincronización de la entrada (evita metaestabilidad)
            rx_sync1 <= rx;
            rx_sync2 <= rx_sync1;
            
            // Paso 2: Lógica del debouncer
            if (rx_sync2 == rx_debounced) begin
                // La entrada es estable, reiniciar contador
                debounce_counter <= 20'b0;
            end else begin
                // La entrada cambió, contar para el debounce
                if (debounce_counter == DEBOUNCE_COUNT - 1) begin
                    // Tiempo de debounce completado, actualizar señal
                    rx_debounced <= rx_sync2;
                    debounce_counter <= 20'b0;
                end else begin
                    // Seguir contando
                    debounce_counter <= debounce_counter + 1;
                end
            end
            
            // Paso 3: Actualizar estado anterior para detección de flancos
            rx_prev <= rx_debounced;
            
            //************************************************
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
        
        counter_next = counter;

        sel_info_next = sel_info;
        reg_counter_next = reg_counter;
        mem_data_counter_next = mem_data_counter;
        tx_next = tx_reg;
        
        case (state_reg) 
            //************************************************
            //*************** ESTADO BEGINNING **************
            //************************************************
            BEGINNING: 
            if (rx_pulse) begin
                state_next = WRITE_INSTRUCTIONS;
                write_inst_mem_flag_next = 1'b1;
            end
            
            //************************************************
            //********** ESTADO WRITE_INSTRUCTIONS **********
            //************************************************
            
            WRITE_INSTRUCTIONS:
            begin
                write_inst_mem_addr_next = counter * 4;
                case (counter)
                    6'd0: write_inst_mem_bus_next = 32'b00100000000010000000000000001010;
                    6'd1: write_inst_mem_bus_next = 32'b00100000000010010000000000010100;
                    6'd2: write_inst_mem_bus_next = 32'b00100000000010100000000000011110;
                    6'd3: write_inst_mem_bus_next = 32'b00111100000010111010101111001101;
                    6'd4: write_inst_mem_bus_next = 32'b00100000000011000000000001100100;
                    6'd5: write_inst_mem_bus_next = 32'b10101111101011000000000000000000;
                    6'd6: write_inst_mem_bus_next = 32'b10000011101011010000000000000000;
                    6'd7: write_inst_mem_bus_next = 32'b00000001101010010111000000100001;
                    6'd8: write_inst_mem_bus_next = 32'b00000001000010010111100000100100;
                    6'd9: write_inst_mem_bus_next = 32'b00000001000010011100000000100101;
                    6'd10: write_inst_mem_bus_next = 32'b00000011000011101100100000100110;
                    6'd11: write_inst_mem_bus_next = 32'b00000001110110011000000000100111;
                    6'd12: write_inst_mem_bus_next = 32'b10100111101011100000000000000100;
                    6'd13: write_inst_mem_bus_next = 32'b10000111101100010000000000000100;
                    6'd14: write_inst_mem_bus_next = 32'b00000010001010101001000000101010;
                    6'd15: write_inst_mem_bus_next = 32'b00000000000010001001100010000000;
                    6'd16: write_inst_mem_bus_next = 32'b00000000000100111010000001000010;
                    6'd17: write_inst_mem_bus_next = 32'b00000000000010101010100001000011;
                    6'd18: write_inst_mem_bus_next = 32'b00000001000101011011000000000100;
                    6'd19: write_inst_mem_bus_next = 32'b00000001000101101011100000000110;
                    6'd20: write_inst_mem_bus_next = 32'b00000001001101011000000000000111;
                    6'd21: write_inst_mem_bus_next = 32'b00110111000100000000000000001111;
                    6'd22: write_inst_mem_bus_next = 32'b10101111101100000000000000001000;
                    6'd23: write_inst_mem_bus_next = 32'b10001111101100000000000000001000;
                    6'd24: write_inst_mem_bus_next = 32'b00111010000100010000000011111111;
                    6'd25: write_inst_mem_bus_next = 32'b00100000000010000000000000000011;
                    6'd26: write_inst_mem_bus_next = 32'b00100000000010110000000000001110;
                    6'd27: write_inst_mem_bus_next = 32'b00100001000010001111111111111111;
                    6'd28: write_inst_mem_bus_next = 32'b00010001000000000000000000000010;
                    6'd29: write_inst_mem_bus_next = 32'b00100001001010010000000000000001;
                    6'd30: write_inst_mem_bus_next = 32'b00001000000000000000000000011010;
                    6'd31: write_inst_mem_bus_next = 32'b00000001010010110101000000100011;
                    6'd32: write_inst_mem_bus_next = 32'b00100000000010110000000000000010;
                    6'd33: write_inst_mem_bus_next = 32'b00100001011010111111111111111111;
                    6'd34: write_inst_mem_bus_next = 32'b00010101011000001111111111111110;
                    6'd35: write_inst_mem_bus_next = 32'b00100001100011000000000000000001;
                    6'd36: write_inst_mem_bus_next = 32'b10010011101011010000000000000000;
                    6'd37: write_inst_mem_bus_next = 32'b00100001101011100000000000110010;
                    6'd38: write_inst_mem_bus_next = 32'b10010111101011110000000000000100;
                    6'd39: write_inst_mem_bus_next = 32'b00000001111011101100000000100011;
                    6'd40: write_inst_mem_bus_next = 32'b10011111101110010000000000001000;
                    6'd41: write_inst_mem_bus_next = 32'b00101011001100000000000000110010;
                    6'd42: write_inst_mem_bus_next = 32'b00001100000000000000000000101110;
                    6'd43: write_inst_mem_bus_next = 32'b00100010001100010000000000000001;
                    6'd44: write_inst_mem_bus_next = 32'b00001000000000000000000000111111;
                    6'd45: write_inst_mem_bus_next = 32'b00100010010100100000000000000001;
                    6'd46: write_inst_mem_bus_next = 32'b00100011111110010000000000000000;
                    6'd47: write_inst_mem_bus_next = 32'b00100001000010000000000000000101;
                    6'd48: write_inst_mem_bus_next = 32'b00001100000000000000000000110101;
                    6'd49: write_inst_mem_bus_next = 32'b00100001001010010000000000000010;
                    6'd50: write_inst_mem_bus_next = 32'b00100011001111110000000000000000;
                    6'd51: write_inst_mem_bus_next = 32'b00000011111000000000000000001000;
                    6'd52: write_inst_mem_bus_next = 32'b00100001010010100000000000000010;
                    6'd53: write_inst_mem_bus_next = 32'b10100111101110000000000000001010;
                    6'd54: write_inst_mem_bus_next = 32'b10100111101100110000000000001101;
                    6'd55: write_inst_mem_bus_next = 32'b00100001011010110000000000001010;
                    6'd56: write_inst_mem_bus_next = 32'b00000011111000000000000000001000;
                    6'd57: write_inst_mem_bus_next = 32'b00100001100011000000000000000010;
                    6'd58: write_inst_mem_bus_next = 32'b00100000000111110000000001100100;
                    6'd59: write_inst_mem_bus_next = 32'b00000011111000001100100000001001;
                    6'd60: write_inst_mem_bus_next = 32'b00100001101011010000000000000001;
                    6'd61: write_inst_mem_bus_next = 32'b00000011111000000000000000001000;
                    6'd62: begin 
                        write_inst_mem_bus_next = 32'b00100001110011100000000000000001;
                        write_inst_mem_flag_next = 1'b0;
                    end
                    default:
                    begin
                        //************************************************
                        //*** INSTRUCCIONES CARGADAS - IR A WAIT_START **
                        //************************************************
                        if (rx_pulse) begin
                            state_next = WAIT_START; // Cambiado para esperar el próximo pulso
                            
                        end
                        //************************************************
                    end
                endcase
                if (counter < 6'd63) counter_next = counter + 1;
            end
            
            //************************************************
            //************** ESTADO WAIT_START ***************
            //************************************************
            WAIT_START:
            begin
                if (rx_pulse) begin
                    state_next = START_PROCESOR;
                    working_flag_next = 1'b1;
                end
            end
            
            //************************************************
            //************* ESTADO START_PROCESOR ************
            //************************************************
            
            START_PROCESOR:
            begin
                
                    //************************************************
                    //****** CONTROL MANUAL: BOTÓN PRESIONADO *******
                    //************************************************
                    //************************************************
                if (in_current_PC_val >= (write_inst_mem_addr_reg + 32'd12)) begin
                    if (rx_pulse) begin
                        state_next = SEND_INFO_1;
                        
                    end
                    working_flag_next = 1'b0;
                    //************************************************
                end
            end
            
            //************************************************
            //************** ESTADO SEND_INFO_1 **************
            //************************************************
            
            SEND_INFO_1:
            begin
                case(sel_info)
                    2'b00: //regs
                    begin
                        //************************************************
                        //********** ENVIANDO INFO DE REGISTROS *********
                        //************************************************
                        if (rx_pulse) begin
                            addr_reg_bank_read_next = reg_counter;
                            tx_next = in_reg_bank_val_read;
                            if (reg_counter == 5'd31) begin
                                sel_info_next = 2'b01;
                            end
                            reg_counter_next = reg_counter + 1;
                        end
                        //************************************************
                    end
                    2'b01: //datamemif (rx_pulse) begin
                    begin
                        //************************************************
                        //******* ENVIANDO INFO DE MEMORIA DE DATOS *****
                        //************************************************
                        if (rx_pulse) begin
                        addr_data_mem_read_next = mem_data_counter * 4;
                        tx_next = in_data_mem_read;
                        if (mem_data_counter == ({DATA_MEM_BUS_ADDR_SIZE{1'b0}} + 3'b111)) begin
                            sel_info_next = 2'b10;
                        end
                        mem_data_counter_next = mem_data_counter + 1;    
                        end
                        //************************************************
                    end
                    default: 
                    begin
                        if (rx_pulse) begin
                            //************************************************
                            //****** INFO ENVIADA - IR A EJECUCIÓN **********
                            //************************************************
                            state_next = GOOD_BYE;
                            //************************************************
                        end
                    end
                endcase    
            end
            
            //************************************************
            //*********** ESTADO EXECT_INSTRUCTION ***********
            //************************************************
            
            EXECT_INSTRUCTION:
            begin
                if (rx_pulse) begin
                    //************************************************
                    //******* EJECUTAR - IR A SEND_INFO_2 ***********
                    //************************************************
                    state_next = GOOD_BYE;
                    //************************************************
                end
            end
            
            //************************************************
            //************** ESTADO SEND_INFO_2 **************
            //************************************************
            SEND_INFO_2:
            begin
                if (rx_pulse) begin
                    //************************************************
                    //********* INFO FINAL - IR A GOOD_BYE ***********
                    //************************************************
                    state_next = GOOD_BYE;
                    //************************************************
                end
            end
            
            //************************************************
            //*************** ESTADO GOOD_BYE ****************
            //************************************************
            GOOD_BYE:
            begin
                if (rx_pulse) begin
                    //************************************************
                    //******* REINICIAR MÁQUINA DE ESTADOS **********
                    //************************************************
                    state_next = GOOD_BYE;
                    //************************************************
                end
            end
        endcase 
    end
        
    assign out_working_flag = working_flag_reg;
    assign out_write_inst_mem_flag = write_inst_mem_flag_reg;
    assign out_write_inst_mem_bus = write_inst_mem_bus_reg;
    assign out_write_inst_mem_addr = write_inst_mem_addr_reg;
    assign out_addr_reg_bank_read = addr_reg_bank_read_reg;
    assign out_addr_data_mem_read = addr_data_mem_read_reg;

    assign tx = tx_reg;

endmodule