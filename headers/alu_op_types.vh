// alu_op_types.vh
`define ADD 3'b111 // Suma, usado en loads, saves y ADDI
`define LS  3'b110 // Menor que..., usado en SLTI
`define XOR 3'b101 // XOR usado en XORI
`define OR  3'b100 // OR usado en ORI
`define LUI 3'b011 
`define AL  3'b010 // Operaciones arimetico logicas