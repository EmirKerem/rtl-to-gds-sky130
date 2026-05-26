`timescale 1ns / 1ps

module alu(
    input  wire [7:0] in1,
    input  wire [7:0] in2,
    input  wire [2:0] op,
    output reg  [7:0] ans
);

always @(*) begin
    ans = 8'd0;
    case (op)
        3'b000: ans = in1 + in2;                          // ADD
        3'b001: ans = in1 - in2;                          // SUB
        3'b010: ans = in1 * in2;                          // MUL (low 8 bits)
        3'b011: ans = (in2 == 8'd0) ? 8'd0 : (in1 / in2); // DIV
        3'b100: ans = in1 & in2;                          // AND
        3'b101: ans = in1 | in2;                          // OR
        3'b110: ans = ~in1;                               // NOT (unary)
        3'b111: ans = in1 ^ in2;                          // XOR
        default: ans = 8'd0;
    endcase
end
endmodule
