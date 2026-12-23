`timescale 1ns/1ps
// Single-clock FIFO with a registered output.
// WIDTH >= 1. DEPTH must be a power of two, at least 2.
module sync_fifo #(parameter integer WIDTH=8, parameter integer DEPTH=16) (
    input wire clk, input wire rst, input wire push, input wire pop,
    input wire [WIDTH-1:0] din, output reg [WIDTH-1:0] dout,
    output wire full, output wire empty, output reg [$clog2(DEPTH):0] level
);
    localparam AW = $clog2(DEPTH);
    reg [WIDTH-1:0] mem [0:DEPTH-1];
    reg [AW-1:0] wptr, rptr;

    assign full  = (level == DEPTH);
    assign empty = (level == 0);

    // Decide eligibility from the flags immediately before the rising edge.
    wire put = push && !full;
    wire get = pop  && !empty;

    always @(posedge clk) begin
        if (rst) begin
            // Old memory contents are unreachable once the queue is empty.
            level <= 0;
            dout <= 0;
            wptr <= 0;
            rptr <= 0;
        end else begin
            // The pointer width implements wraparound for power-of-two depths.
            if (put) begin
                mem[wptr] <= din;
                wptr <= wptr + 1'b1;
            end

            if (get) begin
                dout <= mem[rptr];
                rptr <= rptr + 1'b1;
            end

            // With both or neither accepted, the level holds.
            if (put && !get)
                level <= level + 1'b1;
            else if (get && !put)
                level <= level - 1'b1;
        end
    end
endmodule
