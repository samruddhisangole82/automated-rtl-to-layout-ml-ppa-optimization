`timescale 1ns/1ps
module tb_counters;
    reg clk = 0, rst_n = 0, en = 0;
    wire [31:0] binary, mixed;
    integer n = 0;
    counter32 dut_bin(clk, rst_n, en, binary);
    demo_mod_counter dut_mod(clk, rst_n, en, mixed);
    always #5 clk = ~clk;

    task automatic step(input reset_n, input enable);
        begin
            @(negedge clk);
            rst_n = reset_n;
            en = enable;
            @(posedge clk);
            #1;
            if (!reset_n) n = 0;
            else if (enable) n = n + 1;
            if (binary !== n || mixed !== (n/15)*16 + n%15)
                $fatal(1, "n=%0d binary=%h mixed=%h", n, binary, mixed);
        end
    endtask

    initial begin
        if ($test$plusargs("waves")) begin
            $dumpfile("counters.vcd");
            $dumpvars(0, tb_counters);
        end
        step(0, 1);
        repeat (14) step(1, 1);
        step(1, 0);
        step(1, 1);
        repeat (256) begin
            step(1, 1);
            step(1, 0);
        end
        step(0, 1);
        step(1, 0);
        step(1, 1);
        $display("PASS binary and modulo-15 counters");
        $finish;
    end
endmodule
