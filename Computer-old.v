/**

Some Notes:
1. In this CPU, all reads are asynchronous and all writes are synchronous, 
   to enable memory and register file reads during fetching and decoding
2. We make DataPath as a mediator between memory and control unit, in other words



CPU has a state:
- PC
- RegisterFile
- Flags
and inputs:
- just memory

You should have started with Instruction Set Design, but this way you are just doing non sense.

/*
Instructions:
Jump: 
    (jumpIfV , jumpIfZ , jumpIfC , jumpIfN , jump) * relative or absolute.
Operations: 
    (add,sub,shr,shl,and,or,not,xor,load,load_immediate,read_from_memory,write_to_memory)

    Instruction Anatomy (mapping bits index to meaning, assuming zero is most significant index)
    0 -> JUMP 
    when(jump)
        1 -> absolute , not_relative
        2 -> conditional , not_unconditional
        when(conditional)
            3,4 -> flag
            rest -> address
        when(uncoditional)
            rest -> address
    when(operation)
        1 -> immediate , not_immediate
        2 -> read_from_memory , not write_to_memory
        3,4,5,6 -> function_select
        7,8,9,10,11 -> operand A
        when(immediate)
            rest -> constant
        when(not immediate)
            12,13,14,15,16 -> operand B
*/


module Computer;
    // This might actually make sense for putting CPU and Memory together.
endmodule 

module CPU
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64)
(   
    input wire clock,
    output wire [ADDRESS_SIZE-1:0] address_bus,
    inout wire [DATA_SIZE-1:0] data_bus
);
    // Contains ControlUnit and DataPath and connects to external Memory
endmodule 

module ControlUnit
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64 , parameter INSTRUCTION_SIZE = 32)
(   
    input wire clock,

    output wire [ADDRESS_SIZE-1:0] memory_address,
    input wire [DATA_SIZE-1:0] memory_data,

    output wire [3:0] function_select,
    output wire [REGISTER_FILE_ADDRESS_SIZE-1:0] operand1_address,
    output wire [REGISTER_FILE_ADDRESS_SIZE-1:0] operand2_address,
    output wire [REGISTER_FILE_ADDRESS_SIZE-1:0] destination_address,
    output wire load_constant,
    output wire [DATA_SIZE-1:0] constant,
    output wire read_from_memory,
    output wire write_to_memory,
    output wire enable_load,

    input wire flag_overflow,
    input wire flag_carry,
    input wire flag_negative,
    input wire flag_zero
);

    localparam INDEX_BITS = $clog2(INSTR_PER_FETCH);
    wire [INDEX_BITS-1:0] instr_index = PC[2 +: INDEX_BITS];

    reg [ADDRESS_SIZE-1:0] program_counter = 0;
    reg [INSTRUCTION_SIZE-1:0] current_instruction;

    assign memory_address = program_counter;
    assign current_instruction =
        memory_data_bus[
            (instr_index+1)*INSTRUCTION_SIZE-1 :
            instr_index*INSTRUCTION_SIZE
        ];

    wire [1:0] instruction_category = current_instruction[INSTRUCTION_SIZE-1:INSTRUCTION_SIZE-3];


    always @(posedge clock) begin
        program_counter += INSTRUCTION_SIZE/8;
    end
    
endmodule

module InstructionDecoder #(parameter INSTRUCTION_SIZE = 32 , parameter ADDRESS_SIZE = 64 , parameter REGISTER_ADDRESS_SIZE = 5 , parameter FUNCTION_SIZE = 4) (
    input wire clock,
    output reg [ADDRESS_SIZE-1:0] program_counter,
    input wire[INSTRUCTION_SIZE-1:0] instruction,

    output wire [FUNCTION_SELECTOR_SIZE:0] function_select,
    output wire [REGISTER_ADDRESS_SIZE-1:0] operand1_address,
    output wire [REGISTER_ADDRESS_SIZE-1:0] operand2_address,
    output wire [REGISTER_ADDRESS_SIZE-1:0] destination_address,
    output wire load_constant,
    output wire [DATA_SIZE-1:0] constant,
    output wire read_from_memory,
    output wire write_to_memory,
    output wire enable_load,  

    // inout wire [ADDRESS_SIZE-1:0] program_counter,
    input wire flag_overflow,
    input wire flag_carry,
    input wire flag_negative,
    input wire flag_zero
);
    wire jump = instruction[INSTRUCTION_SIZE-1];
    wire jump_is_absolute = instruction[INSTRUCTION_SIZE-2];
    wire jump_is_conditional = instruction[INSTRUCTION_SIZE-3];
    wire [1:0] jump_condition = instruction[INSTRUCTION_SIZE-4:INSTRUCTION_SIZE-5];
    wire [ADDRESS_SIZE-1:0] jump_address = instruction[INSTRUCTION_SIZE-6:0];

    wire [3:0] flags = {flag_overflow,flag_carry,flag_negative,flag_zero};

    wire is_immediate = instruction[INSTRUCTION_SIZE-2];
    wire from_memory  = instruction[INSTRUCTION_SIZE-3]; 
    wire to_memory = instruction[INSTRUCTION_SIZE-4]; 

    wire [FUNCTION_SELECTOR_SIZE-1:0] operation = instruction[INSTRUCTION_SIZE-5 -: FUNCTION_SELECTOR_SIZE];
    wire [REGISTER_ADDRESS_SIZE-1:0] destination = instruction[INSTRUCTION_SIZE-5-FUNCTION_SELECTOR_SIZE -: REGISTER_ADDRESS_SIZE];
    wire [REGISTER_ADDRESS_SIZE-1:0] operand1     = instruction[INSTRUCTION_SIZE-5-FUNCTION_SELECTOR_SIZE-REGISTER_ADDRESS_SIZE -: REGISTER_ADDRESS_SIZE];
    wire [REGISTER_ADDRESS_SIZE-1:0] operand2     = instruction[INSTRUCTION_SIZE-5-FUNCTION_SELECTOR_SIZE-REGISTER_ADDRESS_SIZE*2 -: REGISTER_ADDRESS_SIZE];
    wire [DATA_SIZE-1:0] immediate_value = instruction[INSTRUCTION_SIZE-5-FUNCTION_SELECTOR_SIZE-REGISTER_ADDRESS_SIZE -:REGISTER_ADDRESS_SIZE];
    // wire datapath_control_word = {operand1_address,operand2_address,destination_address,load_constant,read_from_memory,write_to_memory,enable_load};

    // assign program_counter = (jump && (!jump_is_conditional || (flags[jump_condition])) ) ?
    //                             jump_is_absolute ? jump_address-1 : program_counter+jump_address :
    //                             ADDRESS_SIZE'(z);
    
    
    assign load_constant = is_immediate && !jump;
    assign read_from_memory = from_memory && !jump;
    assign write_to_memory = to_memory && !jump;
    assign enable_load = !is_immediate && !write_to_memory && !jump;   
    
    assign operand1_address = operand1;
    assign operand2_address = operand2;
    assign destination_address = destination;
    assign constant = immediate_value;
    assign function_select = operation;

    always @(posedge clock) begin
        program_counter <= (jump && (!jump_is_conditional || (flags[jump_condition])) ) ?
                                (jump_is_absolute ? jump_address-1 : program_counter+jump_address) :
                                INSTRUCTION_SIZE/8;
    end

    // always @(*) begin
    //     datapath_control_word = 0;
    //     if(jump && (!jump_is_conditional || (flags[jump_condition])) )
    //         program_counter = jump_is_absolute ? jump_address-1 : program_counter+jump_address;
    //     else begin
    //         load_constant = is_immediate;
    //         read_from_memory = from_memory;
    //         to_memory = write_to_memory;
    //         enable_load = !is_immediate && !write_to_memory;   
    //         operand1_address = operand1;
    //         operand2_address = operand2;
    //         constant = immediate_value;
    //     end
    // end
endmodule
    
module DataPath
#(parameter ADDRESS_SIZE = 64 , parameter DATA_SIZE = 64 , parameter REGISTER_FILE_ADDRESS_SIZE = 5 , parameter FUNCTION_SELECTOR_SIZE = 4)
(
    input wire clock,

    output wire [ADDRESS_SIZE-1:0] memory_address,
    inout  wire [DATA_SIZE-1:0] memory_data,
    output wire memory_enable_write,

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
    output wire flag_zero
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

endmodule

// We may use the same memory for instructions and 
// data or a separate one. Either way we will use 
// this same module here.
module Memory 
#(parameter ADDRESS_SIZE = 64 , parameter CELL_SIZE = 8 , parameter CELLS_PER_BLOCK = 8, parameter ACTUAL_ADDRESS_SIZE = 8) 
(
    input wire clock,

    input wire [ADDRESS_SIZE-1:0] address,
    inout wire [CELL_SIZE*CELLS_PER_BLOCK-1:0]    data,
    input wire                    chip_enable,
    input wire                    write_enable
);
    // Credits ChatGPT
    reg [CELL_SIZE*CELLS_PER_BLOCK-1:0] mem [0:(1<<ACTUAL_ADDRESS_SIZE)-1];   // memory array
    wire [ACTUAL_ADDRESS_SIZE-1:0] addr_idx = address[ACTUAL_ADDRESS_SIZE-1:0];

    // aligned access (block base address)
    wire [ACTUAL_ADDRESS_SIZE-1:0] aligned_address = address[ACTUAL_ADDRESS_SIZE-1:0] & ~(CELLS_PER_BLOCK-1);

    // synchronous write     
    always @(posedge clock)
        if (chip_enable && write_enable)
            mem[aligned_address] <= data;        
            // for (i=0 ; i<8 ; i++) 
            //     mem[aligned_address+i] <= data[(i+1)*CELL_SIZE-1:i*CELL_SIZE];        
    
    // asynchronous read
    // wire [CELL_SIZE*CELLS_PER_BLOCK-1:0] read_block;
    // generate
    //     genvar j;
    //     for (j = 0; j < CELLS_PER_BLOCK; j = j + 1) begin : GEN_READ
    //         assign read_block[(j+1)*CELL_SIZE-1 : j*CELL_SIZE] = mem[base + j];
    //     end
    // endgenerate

    assign data = (chip_enable && !write_enable) ? mem[aligned_address] :  {CELL_SIZE*CELLS_PER_BLOCK{1'bz}};  // async read, tri-state output
  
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



