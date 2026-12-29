`timescale 1ns/1ps
module activity_tb;
    reg clk = 0, rst_n = 0, en = 0;
    wire [31:0] count;
    integer cycle;
    `DUT dut (.clk(clk), .rst_n(rst_n), .en(en), .count(count));
    always #(`PERIOD_NS / 2.0) clk = ~clk;

    initial begin
        $dumpfile("activity.vcd");
        $dumpvars(0, activity_tb);
        repeat (4) @(negedge clk);
        rst_n = 1;
        for (cycle = 0; cycle < 120; cycle = cycle + 1) begin
            en = (cycle % 4 != 3);
            @(negedge clk);
        end
        if (count !== (`EXPECTED)) $fatal(1, "Unexpected count %d", count);
        $finish;
    end
endmodule
