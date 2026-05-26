`timescale 1ns / 1ps

// ============================================================
// Half CPU (Part 4)
// 16-bit data path. ALU + Register File (data memory) +
// Instruction Memory (as register file) + Decoder + PC.
// Instruction format (13-bit):
//   [12:10] opcode
//   [9:6]   src1  (4-bit)
//   [5:2]   src2  (4-bit)
//   [1:0]   reserved
// ============================================================


// ------------------------------------------------------------
// ALU (16-bit) - Part 4 operations
// ------------------------------------------------------------
module alu16 (
    input  wire [15:0] a,
    input  wire [15:0] b,
    input  wire [2:0]  op,
    output reg  [15:0] result
);
    always @(*) begin
        case (op)
            3'b000: result = a + b;             // ADD
            3'b001: result = a - b;             // SUB
            3'b010: result = a << b[3:0];       // SHL
            3'b011: result = a >> b[3:0];       // SHR
            3'b100: result = a & b;             // AND
            3'b101: result = a | b;             // OR
            3'b110: result = ~a;                // NOT
            3'b111: result = a ^ b;             // XOR
            default: result = 16'd0;
        endcase
    end
endmodule


// ------------------------------------------------------------
// Decoder
// ------------------------------------------------------------
module decoder (
    input  wire [12:0] instruction,
    output wire [2:0]  opcode,
    output wire [3:0]  src1_addr,
    output wire [3:0]  src2_addr
);
    assign opcode    = instruction[12:10];
    assign src1_addr = instruction[9:6];
    assign src2_addr = instruction[5:2];
endmodule


// ------------------------------------------------------------
// Instruction Memory as Register File (8 x 13-bit)
// ------------------------------------------------------------
module instruction_memory (
    input  wire        clk,
    input  wire        we,
    input  wire [2:0]  waddr,
    input  wire [12:0] wdata,
    input  wire [2:0]  raddr,
    output wire [12:0] instruction
);
    reg [12:0] mem [0:7];

    initial begin
        mem[0] = 13'b000_1010_1111_00; // ADD reg10 + reg15
        mem[1] = 13'b001_1010_1111_00; // SUB reg10 - reg15
        mem[2] = 13'b010_1010_0001_00; // SHL reg10 << 1
        mem[3] = 13'b011_1010_0001_00; // SHR reg10 >> 1
        mem[4] = 13'b100_1010_1111_00; // AND reg10 & reg15
        mem[5] = 13'b101_1010_1111_00; // OR  reg10 | reg15
        mem[6] = 13'b110_1111_0000_00; // NOT ~reg15
        mem[7] = 13'b111_1010_1111_00; // XOR reg10 ^ reg15
    end

    always @(posedge clk) begin
        if (we)
            mem[waddr] <= wdata;
    end

    assign instruction = mem[raddr];
endmodule


// ------------------------------------------------------------
// Data Memory as Register File (16 x 16-bit)
// ------------------------------------------------------------
module data_memory (
    input  wire        clk,
    input  wire        we,
    input  wire [3:0]  waddr,
    input  wire [15:0] wdata,
    input  wire [3:0]  raddr1,
    input  wire [3:0]  raddr2,
    output wire [15:0] rdata1,
    output wire [15:0] rdata2
);
    reg [15:0] regs [0:15];
    integer i;

    initial begin
        for (i = 0; i < 16; i = i + 1)
            regs[i] = 16'd0;
        regs[10] = 16'd10;
        regs[15] = 16'd15;
    end

    always @(posedge clk) begin
        if (we)
            regs[waddr] <= wdata;
    end

    assign rdata1 = regs[raddr1];
    assign rdata2 = regs[raddr2];
endmodule


// ------------------------------------------------------------
// TOP: half_cpu
// ------------------------------------------------------------
module half_cpu (
    input  wire        clk,
    input  wire        rst,
    output wire [15:0] result_out
);
    reg  [2:0]  pc;

    wire [12:0] instr;
    wire [2:0]  opcode;
    wire [3:0]  src1, src2;
    wire [15:0] data1, data2;
    wire [15:0] alu_result;

    always @(posedge clk) begin
        if (rst)
            pc <= 3'd0;
        else
            pc <= pc + 3'd1;
    end

    instruction_memory imem (
        .clk         (clk),
        .we          (1'b0),
        .waddr       (3'd0),
        .wdata       (13'd0),
        .raddr       (pc),
        .instruction (instr)
    );

    decoder dec (
        .instruction (instr),
        .opcode      (opcode),
        .src1_addr   (src1),
        .src2_addr   (src2)
    );

    data_memory dmem (
        .clk    (clk),
        .we     (1'b0),
        .waddr  (4'd0),
        .wdata  (16'd0),
        .raddr1 (src1),
        .raddr2 (src2),
        .rdata1 (data1),
        .rdata2 (data2)
    );

    alu16 alu_inst (
        .a      (data1),
        .b      (data2),
        .op     (opcode),
        .result (alu_result)
    );

    reg [15:0] result_reg;
    always @(posedge clk) begin
        if (rst)
            result_reg <= 16'd0;
        else
            result_reg <= alu_result;
    end

    assign result_out = result_reg;
endmodule
