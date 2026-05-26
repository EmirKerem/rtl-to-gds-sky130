`timescale 1ns / 1ps

// 16-bit address, 16-bit data Register File with read & write.
// PDF says addresses are 16 bits, but 64K registers is not synthesizable
// in a standard ASIC flow. We expose 16-bit address ports as required,
// but only the lower 4 bits index the 16 physical registers.
// Upper address bits are unused (could be wired to selection of a wider
// memory map in a larger system).

module register_file(
    input  wire        clk,
    input  wire        we,
    input  wire [15:0] waddr,
    input  wire [15:0] wdata,
    input  wire [15:0] raddr1,
    input  wire [15:0] raddr2,
    output wire [15:0] rdata1,
    output wire [15:0] rdata2
);

    reg [15:0] regs [0:15];

    always @(posedge clk) begin
        if (we)
            regs[waddr[3:0]] <= wdata;
    end

    assign rdata1 = regs[raddr1[3:0]];
    assign rdata2 = regs[raddr2[3:0]];

endmodule
