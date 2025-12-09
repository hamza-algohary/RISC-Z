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
    input wire [ADDRESS_SIZE-1:0] memory_address,
    input wire [DATA_SIZE-1:0] memory_data
);
    /*
        Here instiate a DataPath and use it.
    */

endmodule

module DataPath
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64 , parameter REGISTER_FILE_ADDRESS_SIZE = 5)
(
    input wire [ADDRESS_SIZE-1:0] memory_address,
    input wire [DATA_SIZE-1:0] memory_data,

    input wire [3:0] function_select,
    input wire [REGISTER_FILE_ADDRESS_SIZE-1:0] operand1_address,
    input wire [REGISTER_FILE_ADDRESS_SIZE-1:0] operand2_address,
    input wire [REGISTER_FILE_ADDRESS_SIZE-1:0] destination_address,
    input wire load_constant,
    input wire [DATA_SIZE-1:0] constant,
    input wire read_from_memory,
    input wire write_to_memory,

    output wire flag_overflow,
    output wire flag_carry,
    output wire flag_negative,
    output wire flag_zero
);
    
endmodule

// We may use the same memory for instructions and 
// data or a separate one. Either way we will use 
// this same module here.
module Memory 
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64 , parameter ACTUAL_ADDRESS_SIZE = 8) 
(
    input wire [ADDRESS_SIZE-1:0] address,
    inout wire [DATA_SIZE-1:0]    data,
    input wire                    chip_enable,
    input wire                    write_enable
);
    
endmodule

module FunctionUnit 
# (parameter SIZE = 64) 
(
    input wire [SIZE-1:0] operand1, 
    input wire [SIZE-1:0] operand2,
    input wire [3:0] function_select, // You may change its size depending on number of available functions/operations
    output wire [SIZE-1:0] result,
    output wire flag_overflow,
    output wire flag_carry,
    output wire flag_negative,
    output wire flag_zero
);
    
endmodule

module RegisterFile 
#(parameter DATA_SIZE = 64, parameter ADDRESS_SIZE = 5)
(
    output wire [DATA_SIZE-1:0] operand1,
    output wire [DATA_SIZE-1:0] operand2,

    input  wire [ADDRESS_SIZE-1:0] operand1_address,
    input  wire [ADDRESS_SIZE-1:0] operand2_address,
    input  wire [ADDRESS_SIZE-1:0] destination_address,
    input  wire [DATA_SIZE-1:0] destination_data,

    input  wire enable_write
);
    
endmodule



