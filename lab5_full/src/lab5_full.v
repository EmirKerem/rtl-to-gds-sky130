`timescale 1ns / 1ps

// ============================================================
// CSE224 - Project Part 5
// Half CPU + Button Debouncer + 7-Segment Display
// (Verilog-2005 port of lab5.sv for OpenLane synthesis)
// 32-bit architecture (matches lab5.sv).
// ============================================================


// ------------------------------------------------------------
// ALU (32-bit)
// ------------------------------------------------------------
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  op,
    output reg  [31:0] result
);
    always @(*) begin
        case (op)
            3'b000: result = a + b;          // ADD
            3'b001: result = a - b;          // SUB
            3'b010: result = a << b[4:0];    // SHL
            3'b011: result = a >> b[4:0];    // SHR
            3'b100: result = a & b;          // AND
            3'b101: result = a | b;          // OR
            3'b110: result = ~a;             // NOT
            3'b111: result = a ^ b;          // XOR
            default: result = 32'd0;
        endcase
    end
endmodule


// ------------------------------------------------------------
// Instruction Memory (8 x 13-bit)
//   [12:10] opcode
//   [9:5]   src1_addr
//   [4:0]   src2_addr
// ------------------------------------------------------------
module instruction_memory (
    input  wire [2:0]  addr,
    output wire [12:0] instruction
);
    reg [12:0] mem [0:7];

    initial begin
        mem[0] = 13'b000_01010_01111; // reg10 + reg15
        mem[1] = 13'b001_01010_01111; // reg10 - reg15
        mem[2] = 13'b010_01010_00001; // reg10 << 1
        mem[3] = 13'b011_01010_00001; // reg10 >> 1
        mem[4] = 13'b100_01010_01111; // reg10 & reg15
        mem[5] = 13'b101_01010_01111; // reg10 | reg15
        mem[6] = 13'b110_01111_00000; // ~reg15
        mem[7] = 13'b111_01010_01111; // reg10 ^ reg15
    end

    assign instruction = mem[addr];
endmodule


// ------------------------------------------------------------
// Data Memory (32 x 32-bit)
// ------------------------------------------------------------
module data_memory (
    input  wire [4:0]  addr1,
    input  wire [4:0]  addr2,
    output wire [31:0] data1,
    output wire [31:0] data2
);
    reg [31:0] mem [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            mem[i] = 32'd0;
        mem[10] = 32'd10;
        mem[15] = 32'd15;
    end

    assign data1 = mem[addr1];
    assign data2 = mem[addr2];
endmodule


// ------------------------------------------------------------
// Decoder
// ------------------------------------------------------------
module decoder (
    input  wire [12:0] instruction,
    output wire [2:0]  opcode,
    output wire [4:0]  src1_addr,
    output wire [4:0]  src2_addr
);
    assign opcode    = instruction[12:10];
    assign src1_addr = instruction[9:5];
    assign src2_addr = instruction[4:0];
endmodule


// ------------------------------------------------------------
// Button Debouncer
// ------------------------------------------------------------
module button_debouncer (
    input  wire clk,
    input  wire btn_in,
    output wire btn_pulse
);
    reg btn_sync_0;
    reg btn_sync_1;
    reg btn_stable;
    reg btn_prev;
    reg [19:0] counter;

    initial begin
        btn_sync_0 = 1'b0;
        btn_sync_1 = 1'b0;
        btn_stable = 1'b0;
        btn_prev   = 1'b0;
        counter    = 20'd0;
    end

    always @(posedge clk) begin
        btn_sync_0 <= btn_in;
        btn_sync_1 <= btn_sync_0;
    end

    always @(posedge clk) begin
        if (btn_sync_1 != btn_stable) begin
            if (counter >= 20'd999_999) begin
                btn_stable <= btn_sync_1;
                counter    <= 20'd0;
            end else begin
                counter <= counter + 20'd1;
            end
        end else begin
            counter <= 20'd0;
        end
    end

    always @(posedge clk) begin
        btn_prev <= btn_stable;
    end

    assign btn_pulse = btn_stable & ~btn_prev;
endmodule


// ------------------------------------------------------------
// 7-Segment Display Driver (8 digit, multiplexed)
// ------------------------------------------------------------
module seven_segment_driver (
    input  wire        clk,
    input  wire [31:0] value,
    output reg  [7:0]  an,
    output reg  [6:0]  seg
);
    reg [19:0] refresh_counter;
    wire [2:0] digit_sel;
    reg  [3:0] digit;

    initial refresh_counter = 20'd0;

    always @(posedge clk)
        refresh_counter <= refresh_counter + 20'd1;

    assign digit_sel = refresh_counter[19:17];

    always @(*) begin
        case (digit_sel)
            3'd0: digit = value[3:0];
            3'd1: digit = value[7:4];
            3'd2: digit = value[11:8];
            3'd3: digit = value[15:12];
            3'd4: digit = value[19:16];
            3'd5: digit = value[23:20];
            3'd6: digit = value[27:24];
            3'd7: digit = value[31:28];
            default: digit = 4'd0;
        endcase
    end

    always @(*) begin
        an = 8'b1111_1111;
        an[digit_sel] = 1'b0;
    end

    always @(*) begin
        case (digit)
            4'h0: seg = 7'b1000000;
            4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100;
            4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001;
            4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010;
            4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0010000;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b0000011;
            4'hC: seg = 7'b1000110;
            4'hD: seg = 7'b0100001;
            4'hE: seg = 7'b0000110;
            4'hF: seg = 7'b0001110;
            default: seg = 7'b1111111;
        endcase
    end
endmodule


// ------------------------------------------------------------
// TOP MODULE
// ------------------------------------------------------------
module lab5_full (
    input  wire        clk,
    input  wire        btn,
    output wire [7:0]  an,
    output wire [6:0]  seg
);
    reg  [2:0]  pc;
    wire        btn_pulse;

    wire [12:0] instruction;
    wire [2:0]  opcode;
    wire [4:0]  src1_addr, src2_addr;
    wire [31:0] data1, data2;
    wire [31:0] alu_result;

    initial pc = 3'd0;

    button_debouncer btn_deb (
        .clk       (clk),
        .btn_in    (btn),
        .btn_pulse (btn_pulse)
    );

    // 3-bit PC naturally wraps 7 -> 0, so all 8 instructions are reached.
    always @(posedge clk) begin
        if (btn_pulse)
            pc <= pc + 3'd1;
    end

    instruction_memory imem (
        .addr        (pc),
        .instruction (instruction)
    );

    decoder dec (
        .instruction (instruction),
        .opcode      (opcode),
        .src1_addr   (src1_addr),
        .src2_addr   (src2_addr)
    );

    data_memory dmem (
        .addr1 (src1_addr),
        .addr2 (src2_addr),
        .data1 (data1),
        .data2 (data2)
    );

    alu alu_inst (
        .a      (data1),
        .b      (data2),
        .op     (opcode),
        .result (alu_result)
    );

    seven_segment_driver sseg (
        .clk   (clk),
        .value (alu_result),
        .an    (an),
        .seg   (seg)
    );
endmodule
