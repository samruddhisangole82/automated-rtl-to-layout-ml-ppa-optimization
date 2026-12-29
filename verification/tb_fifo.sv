`timescale 1ns/1ps
module tb_fifo;
    parameter DEPTH = 5;
    reg clk = 0, rst_n = 0, wr_en = 0, rd_en = 0;
    reg [7:0] din;
    wire [7:0] dout;
    wire full, empty;
    fifo #(.DATA_WIDTH(8), .DEPTH(DEPTH)) dut (.*);
    always #5 clk = ~clk;

    reg [7:0] model [0:DEPTH-1];
    reg [7:0] expected = 0;
    integer head = 0, count = 0, i, seed = 8530;
    task automatic step(input wr, input rd, input [7:0] data);
        reg pop, push;
        begin
            @(negedge clk);
            rst_n = 1;
            wr_en = wr;
            rd_en = rd;
            din = data;
            pop = rd && count > 0;
            push = wr && count < DEPTH;
            @(posedge clk);
            if (push) model[(head+count)%DEPTH] = data;
            if (pop) begin
                expected = model[head];
                head = (head+1)%DEPTH;
            end
            count = count + push - pop;
            #1;
            if (dout !== expected || full !== (count==DEPTH) || empty !== (count==0))
                $fatal(1, "FIFO count=%d got=%h expected=%h", count, dout, expected);
        end
    endtask

    initial begin
        if ($test$plusargs("waves")) begin
            $dumpfile("fifo.vcd");
            $dumpvars(0, tb_fifo);
        end
        step(0,1,0);
        for (i = 0; i <= DEPTH; i = i+1) step(1,0,i);
        step(1,1,99);
        step(1,1,42);  // both accepted, write resumes at the wrapped address
        step(0,1,0);
        repeat (512) step($random(seed), $random(seed), $random(seed));
        repeat (DEPTH+1) step(0,1,0);
        $display("PASS synchronous FIFO DEPTH=%0d", DEPTH);
        $finish;
    end
endmodule
