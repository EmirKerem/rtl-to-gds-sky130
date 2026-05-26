`timescale 1ns / 1ps

module alu_flags(
    input  wire [7:0] in1,
    input  wire [7:0] in2,
    input  wire [2:0] op,
    output reg  [7:0] result,
    output reg        carry,
    output reg        overflow,
    output wire       zero,
    output wire       sign
);

    reg [8:0]  add_tmp;   // 9-bit for ADD carry
    reg [15:0] mul_tmp;   // 16-bit for full MUL result

    always @(*) begin
        result   = 8'd0;
        carry    = 1'b0;
        overflow = 1'b0;
        add_tmp  = 9'd0;
        mul_tmp  = 16'd0;

        case (op)
            3'b000: begin // ADD
                add_tmp  = {1'b0, in1} + {1'b0, in2};
                result   = add_tmp[7:0];
                carry    = add_tmp[8];
                overflow = (~in1[7] & ~in2[7] &  result[7]) |
                           ( in1[7] &  in2[7] & ~result[7]);
            end

            3'b001: begin // SUB
                result   = in1 - in2;
                carry    = (in1 >= in2);
                overflow = ( in1[7] & ~in2[7] & ~result[7]) |
                           (~in1[7] &  in2[7] &  result[7]);
            end

            3'b010: begin // MUL (low 8 bits in result, carry if upper 8 bits non-zero)
                mul_tmp  = in1 * in2;
                result   = mul_tmp[7:0];
                carry    = |mul_tmp[15:8];
                overflow = |mul_tmp[15:8];
            end

            3'b011: begin // DIV
                result = (in2 == 8'd0) ? 8'd0 : (in1 / in2);
            end

            3'b100: begin // AND
                result = in1 & in2;
            end

            3'b101: begin // OR
                result = in1 | in2;
            end

            3'b110: begin // NOT (unary)
                result = ~in1;
            end

            3'b111: begin // XOR
                result = in1 ^ in2;
            end

            default: begin
                result   = 8'd0;
                carry    = 1'b0;
                overflow = 1'b0;
            end
        endcase
    end

    assign zero = (result == 8'd0);
    assign sign = result[7];

endmodule
