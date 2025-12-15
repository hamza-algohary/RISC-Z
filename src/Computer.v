/* verilator lint_off SIDEEFFECT */ // allows function calls in array literals

/*
State
    Data bus size = 32
    Address bus = 32 
    Register size = 32
    Instruction size = 32
    # registers = 4
State Interface
    Input
    Output
Instructions = 12
    - add
    - sub
    - and
    - not
    - jump_abs_if_carry
    - jump_abs_if_zero
    - jump_abs
    - jump_rel_if_carry
    - jump_rel_if_zero
    - jump_rel
*/
module Computer;
    reg clock;

    // Interconnect wires
    wire [1:0] flags;
    wire [31:0] next_instruction_address;
    wire [31:0] current_instruction;
    wire [31:0] a;
    wire [31:0] b;

    wire [1:0] next_flags;
    wire [31:0] after_next_instruction_address;
    wire [31:0] a_address;
    wire [31:0] b_address;
    wire [31:0] write_address;
    wire [31:0] write_data;
    wire [1:0] transfer_operation;
    wire [31:0] memory_address;
    wire enable_transfer;

    // Instantiate State
    ComputerState state (
        .flags(flags),
        .next_instruction_address(next_instruction_address),
        .current_instruction(current_instruction),
        .a(a),
        .b(b),

        .next_flags(next_flags),
        .after_next_instruction_address(after_next_instruction_address),
        .a_address(a_address),
        .b_address(b_address),
        .write_address(write_address),
        .write_data(write_data),
        .transfer_operation(transfer_operation),
        .memory_address(memory_address),
        .enable_transfer(enable_transfer),
        .clock(clock)
    );

    // Instantiate Execution Unit
    ComputerExecutionUnit exec (
        .next_flags(next_flags),
        .after_next_instruction_address(after_next_instruction_address),
        .a_address(a_address),
        .b_address(b_address),
        .write_address(write_address),
        .write_data(write_data),
        .transfer_operation(transfer_operation),
        .memory_address(memory_address),
        .enable_transfer(enable_transfer),

        .flags(flags),
        .next_instruction_address(next_instruction_address),
        .current_instruction(current_instruction),
        .a(a),
        .b(b)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end

    // Dump everything
    initial begin
        $dumpfile("computer.vcd");
        $dumpvars(0, Computer);
        #300 $finish;
    end
endmodule


module ComputerState (
    output wire[1:0] flags,
    output wire[31:0] next_instruction_address,
    output wire[31:0] current_instruction,
    output wire[31:0] a,
    output wire[31:0] b,

    input wire[1:0] next_flags,
    input wire[31:0] after_next_instruction_address,
    input wire[31:0] a_address,
    input wire[31:0] b_address,
    input wire[31:0] write_address,
    input wire[31:0] write_data,
    input wire[1:0] transfer_operation,
    input wire[31:0] memory_address,
    input wire enable_transfer,
    input wire clock
);
    localparam DATA_SIZE = 32;
    localparam ADDR_SIZE = DATA_SIZE;
    localparam REG_SIZE = DATA_SIZE;

    localparam REG_COUNT = 4;
    localparam FLAG_COUNT = 2;

    typedef reg[REG_SIZE-1:0] register;
    
    register register_file [REG_COUNT];
    register program_counter; 
    register instruction_register;
    
    reg [FLAG_COUNT-1:0] flags_register;
    
    register data_memory [64];
    register instruction_memory [64];

    localparam OP_REG = 0 , OP_FROM_MEMORY = 1 , OP_TO_MEMORY = 2;

    assign a = register_file[a_address];
    assign b = register_file[b_address];
    assign flags = flags_register;
    assign current_instruction = instruction_register;
    assign next_instruction_address = program_counter;

    always @(posedge clock) begin
        // Fetch
        program_counter = after_next_instruction_address;
        // Decode
        instruction_register = instruction_memory[program_counter];
        // Transfer
        if (enable_transfer) begin
            case (transfer_operation)
                OP_REG: begin
                    register_file[write_address] = write_data;
                end 
                OP_FROM_MEMORY : begin
                    register_file[write_address] = data_memory[memory_address];
                end
                OP_TO_MEMORY : begin
                    data_memory[memory_address] = register_file[write_address];
                end
                default: begin end
            endcase
            flags_register = next_flags;
        end
        // Flags update

        // Print current instruction and arguments
        $display("Time %0t | PC=%0d | Instruction=0x%08h | a_addr=%0d b_addr=%0d dest_addr=%0d", 
                 $time, program_counter, instruction_register, a_address, b_address, write_address);

    end

        // --------------------------------------------------
    // TEST INITIALIZATION (simulation only)
    // --------------------------------------------------
    initial begin
        integer i;

        // Initialize registers
        for (i = 0; i < REG_COUNT; i = i + 1)
            register_file[i] = 0;

        // Initialize memories
        for (i = 0; i < 5; i = i + 1) begin
            instruction_memory[i] = 0;
            data_memory[i] = 0;
        end

        // Initialize state
        program_counter = 0;
        instruction_register = 0;
        flags_register = 0;

        // --------------------------------------------------
        // Simple test program
        // Instruction format (your decode):
        // [31:24] opcode
        // [23:19] dest
        // [18:14] a
        // [13:9]  b
        // --------------------------------------------------

        instruction_memory[0] = 32'b0;
        // // PUT r0 = 10
        // instruction_memory[1] = {8'd16, 5'd0, 19'd10};
        // // PUT r1 = 20
        // instruction_memory[2] = {8'd16, 5'd1, 19'd20};
        // // ADD r2 = r0 + r1
        // instruction_memory[3] = {8'd0, 5'd2, 5'd0, 5'd1, 9'd0};
        // // SUB r3 = r1 - r0
        // instruction_memory[4] = {8'd1, 5'd3, 5'd1, 5'd0, 9'd0};


        instruction_memory[1 +: 10] = '{
            PUT(0, 10),
            PUT(1, 20),
            ADD(2, 1, 0),
            SUB(3, 1, 0),
            PUT(0 , 5),
            PUT(1 , 1),
            SUB(0 , 0 , 1),
            JZ(10),
            J(7),
            HALT()
        };

        // instruction_memory[1] = PUT(0 , 10);
        // instruction_memory[2] = PUT(1 , 20);
        // instruction_memory[3] = ADD(2 , 1 , 0);
        // instruction_memory[4] = SUB(3 , 1 , 0);
        // instruction_memory[5] = HALT(); 
    end

endmodule


// Opcodes
localparam OP_ADD  = 8'd0;
localparam OP_SUB  = 8'd1;
localparam OP_SHR  = 8'd2;
localparam OP_SHL  = 8'd3;
localparam OP_AND  = 8'd4;
localparam OP_NOT  = 8'd5;

localparam OP_J    = 8'd6;
localparam OP_JR   = 8'd7;
localparam OP_JZ   = 8'd8;
localparam OP_JC   = 8'd9;
localparam OP_JRZ  = 8'd11;
localparam OP_JRC  = 8'd12;

localparam OP_MOV  = 8'd13;
localparam OP_LOAD = 8'd14;
localparam OP_SAVE = 8'd15;
localparam OP_PUT  = 8'd16;
localparam OP_HALT = 8'd17;


module ComputerExecutionUnit (
    output logic[1:0] next_flags,
    output logic[31:0] after_next_instruction_address,
    output logic[31:0] a_address,
    output logic[31:0] b_address,
    output logic[31:0] write_address,
    output logic[31:0] write_data,
    output logic[1:0] transfer_operation,
    output logic[31:0] memory_address,
    output logic enable_transfer,

    input wire[1:0] flags,
    input wire[31:0] next_instruction_address,
    input wire[31:0] current_instruction,
    input wire[31:0] a,
    input wire[31:0] b
);
    wire flag_carry = flags[0];
    wire flag_zero = flags[1];

    logic next_flag_carry;
    assign next_flags[0] = next_flag_carry;

    logic next_flag_zero;
    assign next_flag_zero = write_data == 0; 
    assign next_flags[1] = next_flag_zero;
    //next_flags[1];
    // logic [32:0] arithmetic_result = {next_flag_carry,write_data};
    // assign next_flag_zero = write_data == 0; 

    wire [7:0] operation = current_instruction[31-:8];
    wire [4:0] dest_reg_addr = current_instruction[23-:5];     wire [31:0] jump_addr = current_instruction[23:0];
    wire [4:0] a_reg_addr = current_instruction[18-:5];        wire [31:0] memory_addr = current_instruction[18:0];  wire [31:0] constant = current_instruction[18:0];
    wire [4:0] b_reg_addr = current_instruction[13-:5];        

    // assign enable_transfer = 1;

    // localparam OP_ADD = 0;
    // localparam OP_SUB = 1;
    // localparam OP_SHR = 2;
    // localparam OP_SHL = 3;
    // localparam OP_AND = 4;
    // localparam OP_NOT = 5;

    // localparam OP_J  = 6;    // Jump
    // localparam OP_JR = 7;   // Jump relative
    // localparam OP_JZ = 8;   // Jump if zero
    // localparam OP_JC = 9;   // Jump if carry
    // localparam OP_JRZ = 11;  // Jump relative if zero
    // localparam OP_JRC = 12;  // Jump relative if carry

    // localparam OP_MOV = 13;
    // localparam OP_LOAD = 14;
    // localparam OP_SAVE = 15;
    // localparam OP_PUT = 16;

    // localparam OP_HALT = 17;

    always @(*) begin
        after_next_instruction_address = next_instruction_address+1;
        write_address = dest_reg_addr;
        memory_address = memory_addr;
        transfer_operation = 0;
        a_address = a_reg_addr;
        b_address = b_reg_addr; 
        write_data = 0;
        next_flag_carry = flag_carry;
        // arithmetic_result = 32'b0;

        if (operation >= OP_J && operation <= OP_JRC) 
            enable_transfer = 0;
        else 
            enable_transfer = 1;
        
        case (operation)
            OP_ADD : {next_flag_carry , write_data} = a + b;
            OP_SUB : {next_flag_carry , write_data} = a - b;
            OP_SHR : write_data = a >> 1;
            OP_SHL : write_data = a << 1;
            OP_AND : write_data = a & b;
            OP_NOT : write_data = ~a;

            OP_MOV : write_data = a;
            OP_LOAD : transfer_operation = 1;
            OP_SAVE : transfer_operation = 2;
            OP_PUT  : write_data = constant;
        
            OP_J   : after_next_instruction_address = jump_addr;
            OP_JR  : after_next_instruction_address = next_instruction_address + jump_addr - 1;
            OP_JZ  : if (flag_zero) after_next_instruction_address = jump_addr;
            OP_JC  : if (flag_carry) after_next_instruction_address = jump_addr;
            OP_JRZ : if (flag_zero) after_next_instruction_address = next_instruction_address + jump_addr - 1;
            OP_JRC : if (flag_carry) after_next_instruction_address = next_instruction_address + jump_addr - 1;

            OP_HALT : begin
                enable_transfer = 0;
                after_next_instruction_address = next_instruction_address;
            end 
            default: begin end
        endcase        
    end
endmodule

// R-type: opcode, rd, ra, rb
function automatic logic [31:0] encode_r(input logic [7:0] opcode, input logic [4:0] rd, input logic [4:0] ra, input logic [4:0] rb);
    return { opcode, rd, ra, rb, 9'b0 };
endfunction

// I-type: opcode, rd, imm (19-bit)
function automatic logic [31:0] encode_i(input logic [7:0] opcode, input logic [4:0] rd, input logic [18:0] imm);
    return { opcode, rd, imm };
endfunction

// J-type: opcode, address (24-bit)
function automatic logic [31:0] encode_j(input logic [7:0] opcode , input logic [23:0] addr);
    return { opcode, addr };
endfunction

    function automatic logic [31:0] ADD(input logic [4:0] rd, ra, rb);
        return encode_r(OP_ADD, rd, ra, rb);
    endfunction

    function automatic logic [31:0] SUB(input logic [4:0] rd, ra, rb);
        return encode_r(OP_SUB, rd, ra, rb);
    endfunction

    function automatic logic [31:0] AND_(input logic [4:0] rd, ra, rb);
        return encode_r(OP_AND, rd, ra, rb);
    endfunction

    function automatic logic [31:0] NOT_(input logic [4:0] rd, ra);
        return encode_r(OP_NOT, rd, ra, 5'd0);
    endfunction

    function automatic logic [31:0] MOV(input logic [4:0] rd, ra);
        return encode_r(OP_MOV, rd, ra, 5'd0);
    endfunction

    function automatic logic [31:0] PUT(input logic [4:0] rd, input logic [18:0] imm);
        return encode_i(OP_PUT, rd, imm);
    endfunction

    function automatic logic [31:0] LOAD(input logic [4:0] rd, input logic [18:0] addr);
        return encode_i(OP_LOAD, rd, addr);
    endfunction

    function automatic logic [31:0] SAVE(input logic [4:0] ra, input logic [18:0] addr);
        return encode_i(OP_SAVE, ra, addr);
    endfunction

    function automatic logic [31:0] J(input logic [23:0] addr);
        return encode_j(OP_J, addr);
    endfunction

    function automatic logic [31:0] JZ(input logic [23:0] addr);
        return encode_j(OP_JZ, addr);
    endfunction

    function automatic logic [31:0] JC(input logic [23:0] addr);
        return encode_j(OP_JC, addr);
    endfunction

    function automatic logic [31:0] JR(input logic [23:0] rel);
        return encode_j(OP_JR, rel);
    endfunction

    function automatic logic [31:0] HALT();
        return {OP_HALT, 24'b0};
    endfunction

        // // AND r0 = r0 & r1
        // instruction_memory[5] = {8'd4, 5'd0, 5'd0, 5'd1, 9'd0};
        // // NOT r1 = ~r1
        // instruction_memory[6] = {8'd5, 5'd1, 5'd1, 5'd0, 9'd0};
        // // SHL r2 = r2 << 1
        // instruction_memory[7] = {8'd3, 5'd2, 5'd2, 5'd0, 9'd0};
        // // Jump absolute to PC=2 (loop)
        // instruction_memory[8] = {8'd6, 24'd2};
        // // NOP
        // instruction_memory[9] = 32'b0;


