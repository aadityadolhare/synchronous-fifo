`timescale 1ns/1ps
// Independent queue model shifts cells on a read. The DUT uses circular pointers.
module tb_fifo #(parameter integer DEPTH=16, parameter integer WIDTH=8);
    reg clk=0,rst=0,push=0,pop=0;
    reg [WIDTH-1:0] din=0, last=0;
    wire [WIDTH-1:0] dout;
    wire [$clog2(DEPTH):0] level;
    wire full,empty;
    integer used=0,steps=0,i;
    reg [WIDTH-1:0] model [0:DEPTH-1];
    reg [31:0] rng=32'h504e4531;
    always #5 clk=~clk;
    sync_fifo #(.WIDTH(WIDTH),.DEPTH(DEPTH)) dut(
        .clk(clk),.rst(rst),.push(push),.pop(pop),.din(din),.dout(dout),
        .level(level),.full(full),.empty(empty));
    task automatic step(input request_w,input request_r,input [WIDTH-1:0] value,input reset);
        integer j;
        reg take_in,take_out;
        begin
            @(negedge clk);
            push=request_w; pop=request_r; din=value; rst=reset;
            take_in = push && used < DEPTH;
            take_out = pop && used > 0;
            if (reset) begin used=0; last=0; end
            else begin
                if (take_out) begin
                    last=model[0];
                    for(j=1;j<used;j=j+1) model[j-1]=model[j];
                    used=used-1;
                end
                if (take_in) begin model[used]=value; used=used+1; end
            end
            // Wait one nanosecond for the registered results in this simulation.
            @(posedge clk); #1;
            steps=steps+1;
            if (level !== used[$clog2(DEPTH):0] || full !== (used==DEPTH) ||
                empty !== (used==0) || dout !== last) begin
                $display("step=%0d rst=%b push=%b pop=%b din=%h",steps,rst,push,pop,din);
                $display("expected level=%0d full=%b empty=%b dout=%h",used,used==DEPTH,used==0,last);
                $fatal(1,"actual   level=%0d full=%b empty=%b dout=%h",level,full,empty,dout);
            end
        end
    endtask
    initial begin
        if (WIDTH < 1 || DEPTH < 2 || (DEPTH & (DEPTH-1)) != 0)
            $fatal(1, "Use WIDTH >= 1 and a power-of-two DEPTH >= 2");
        if (DEPTH==16 && WIDTH==8) begin
            $dumpfile("build/fifo.vcd");
            $dumpvars(0,tb_fifo);
        end
        // Directed cases. Each step takes push, pop, input data and reset.
        step(0,0,0,1);
        step(0,1,0,0);                       // Empty read is blocked.
        step(1,1,8'h11,0);                   // Empty, accept only push.
        for (i=1;i<DEPTH;i=i+1) step(1,0,i,0);
        step(1,0,8'hff,0);                   // Full write is blocked.
        step(1,1,8'hff,0);                   // Full, accept only pop.
        for (i=0;i<3*DEPTH;i=i+1) step(1,1,i+64,0);
        for (i=0;i<DEPTH;i=i+1) step(0,1,0,0);
        step(1,0,8'h63,0);
        step(1,1,8'h88,1);                   // Reset wins over requests.
        for (i=0;i<1000;i=i+1) begin
            // Deterministic pseudo-random requests for a reproducible failure.
            rng = 1664525*rng + 1013904223;
            step(rng[31],rng[29],rng[WIDTH-1:0],0);
        end
        for (i=0;i<DEPTH;i=i+1) step(0,1,0,0);
        // Fill every slot, reset, then read back a fresh byte.
        for (i=0; i<DEPTH; i=i+1) step(1,0,i,0);
        step(0,0,0,1);
        step(1,0,8'hA5,0);
        step(0,1,0,0);
        $display("PASS FIFO width=%0d depth=%0d | %0d checked cycles incl. 1000 random",WIDTH,DEPTH,steps);
        $finish;
    end
endmodule
