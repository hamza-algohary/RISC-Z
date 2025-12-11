/**

Some Notes:
1. In this CPU, all reads are asynchronous and all writes are synchronous, 
   to enable memory and register file reads during fetching and decoding
2. We make DataPath as a mediator between memory and control unit, in other words
*/





// These should probably be your test benches? I don't know.

module Computer;
    // This might actually make sense for putting CPU and Memory together.
endmodule 

module CPU;
    // Contains ControlUnit and DataPath and connects to external Memory
endmodule 

module ControlUnit
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64)
(   
    input wire clock,
    input wire [ADDRESS_SIZE-1:0] memory_address,
    input wire [DATA_SIZE-1:0] memory_data
);
    /*
        Here instiate a DataPath and use it.
    */

endmodule

module DataPath
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64 , parameter REGISTER_FILE_ADDRESS_SIZE = 5 , parameter FUNCTION_SELECTOR_SIZE = 4)
(
    input wire clock,

    input wire [ADDRESS_SIZE-1:0] memory_address,
    inout wire [DATA_SIZE-1:0] memory_data,
    input wire memory_enable_write,

    input wire [3:0] function_select,
    input wire [REGISTER_FILE_ADDRESS_SIZE-1:0] operand1_address,
    input wire [REGISTER_FILE_ADDRESS_SIZE-1:0] operand2_address,
    input wire [REGISTER_FILE_ADDRESS_SIZE-1:0] destination_address,
    input wire load_constant,
    input wire [DATA_SIZE-1:0] constant,
    input wire read_from_memory,
    input wire write_to_memory,
    input wire enable_load,

    output wire flag_overflow,
    output wire flag_carry,
    output wire flag_negative,
    output wire flag_zero,

    output reg [DATA_SIZE-1:0] program_counter
);
    wire [DATA_SIZE-1:0] operand1;
    wire [DATA_SIZE-1:0] operand2;
    wire [DATA_SIZE-1:0] destination;

    assign memory_address = write_to_memory || read_from_memory ? operand1 : DATA_SIZE'(z);
    assign memory_data = write_to_memory ? operand2 : DATA_SIZE'(z);
    assign memory_enable_write = write_to_memory;

    RegisterFile #(DATA_SIZE,REGISTER_FILE_ADDRESS_SIZE) rf (
        .clock(clock),
        .operand1(operand1),
        .operand2(operand2),
        .destination_data(destination),
        .operand1_address(operand1_address),
        .operand2_address(operand2_address),
        .destination_address(destination_address),
        .enable_write(enable_load)
    );

    FunctionUnit #(DATA_SIZE,FUNCTION_SELECTOR_SIZE) alu (
        .operand1(operand1),
        .operand2(load_constant?constant:operand2),
        .function_select(function_select),
        .result(read_from_memory?memory_data:destination),
        .flag_overflow(flag_overflow),
        .flag_carry(flag_carry),
        .flag_negative(flag_negative),
        .flag_zero(flag_zero)
    );

    always @(posedge clock) begin
        // program_counter = 
    end

endmodule

// We may use the same memory for instructions and 
// data or a separate one. Either way we will use 
// this same module here.
module Memory 
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64 , parameter ACTUAL_ADDRESS_SIZE = 8) 
(
    input wire clock,

    input wire [ADDRESS_SIZE-1:0] address,
    inout wire [DATA_SIZE-1:0]    data,
    input wire                    chip_enable,
    input wire                    write_enable
);
    // Credits ChatGPT
    reg [DATA_SIZE-1:0] mem [0:(1<<ACTUAL_ADDRESS_SIZE)-1];   // memory array
    wire [ACTUAL_ADDRESS_SIZE-1:0] addr_idx = address[ACTUAL_ADDRESS_SIZE-1:0];

    always @(posedge clock)
        if (chip_enable && write_enable)
            mem[addr_idx] <= data;                          // synchronous write

    assign data = (chip_enable && !write_enable) ? mem[addr_idx] : 'bz;  // async read, tri-state output
  
endmodule

/** Purely unsigned integer operations */
module FunctionUnit 
# (parameter SIZE = 64 , parameter FUNCTION_SELECTOR_SIZE = 4) 
(
    input wire [SIZE-1:0] operand1, 
    input wire [SIZE-1:0] operand2,
    input wire [FUNCTION_SELECTOR_SIZE-1:0] function_select, // You may change its size depending on number of available functions/operations
    output wire [SIZE-1:0] result,
    output wire flag_overflow,
    output wire flag_carry,
    output wire flag_negative,
    output wire flag_zero
);  
    localparam OP_ADD = FUNCTION_SELECTOR_SIZE'(d1),
               OP_SUB = FUNCTION_SELECTOR_SIZE'(d2),
               OP_SHR = FUNCTION_SELECTOR_SIZE'(d3),
               OP_SHL = FUNCTION_SELECTOR_SIZE'(d4),
               OP_AND = FUNCTION_SELECTOR_SIZE'(d5),
               OP_OR  = FUNCTION_SELECTOR_SIZE'(d6),
               OP_NOT = FUNCTION_SELECTOR_SIZE'(d7),
               OP_XOR = FUNCTION_SELECTOR_SIZE'(d8),
               OP_LD = FUNCTION_SELECTOR_SIZE'(d9);
               
    wire [SIZE:0] out;
    
    assign out = 
        function_select == OP_ADD ? operand1 + operand2 :
        function_select == OP_SUB ? operand1 - operand2 :
        function_select == OP_SHR ? operand1 >> 1 :
        function_select == OP_SHL ? operand1 << 1 :
        function_select == OP_AND ? operand1 & operand2 :
        function_select == OP_OR  ? operand1 | operand2 :
        function_select == OP_NOT ? ~operand1 :
        function_select == OP_XOR ? operand1 ^ operand2 : 
        function_select == OP_LD ? operand1 : 
        DATA_SIZE'(dz);

    // Split result and carry
    assign flag_carry = out[SIZE];
    assign result     = out[SIZE-1:0];

    // Flags
    assign flag_zero     = (result == 0);
    assign flag_negative = result[SIZE-1];

    
    // Overflow logic for add/sub (Credits: ChatGPT)
    assign flag_overflow =
        (function_select == OP_ADD && (operand1[SIZE-1] == operand2[SIZE-1]) && (result[SIZE-1] != operand1[SIZE-1])) ||
        (function_select == OP_SUB && (operand1[SIZE-1] != operand2[SIZE-1]) && (result[SIZE-1] != operand1[SIZE-1]));

endmodule


// Asynchronous Reads and Synchronous Writes.
module RegisterFile 
#(parameter DATA_SIZE = 64, parameter ADDRESS_SIZE = 5)
(
    input wire clock,

    output wire [DATA_SIZE-1:0] operand1,
    output wire [DATA_SIZE-1:0] operand2,
    input  wire [DATA_SIZE-1:0] destination_data,

    input  wire [ADDRESS_SIZE-1:0] operand1_address,
    input  wire [ADDRESS_SIZE-1:0] operand2_address,
    input  wire [ADDRESS_SIZE-1:0] destination_address,

    input  wire enable_write
);

    reg [DATA_SIZE-1:0] file [2<<(ADDRESS_SIZE-1)];

    assign operand1 = file[operand1_address];
    assign operand2 = file[operand2_address];

    always @(posedge clock) begin
        if (enable_write) 
            file[destination_address] <= destination_data;
    end
    
endmodule



