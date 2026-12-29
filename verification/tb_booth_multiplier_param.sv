`timescale 1ns/1ps
module tb_booth_multiplier_param;
    parameter WIDTH = 16;
    localparam PRODUCT_WIDTH = 2*WIDTH;
    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg signed [WIDTH-1:0] a = 0, b = 0;
    wire signed [PRODUCT_WIDTH-1:0] product;
    wire done, busy;
    integer failures = 0;
    integer seed = 1733;

    booth_multiplier #(.WIDTH(WIDTH), .PRODUCT_WIDTH(PRODUCT_WIDTH)) dut (.*);
    always #5 clk = ~clk;

    task automatic run_case(input integer av, input integer bv);
        reg signed [PRODUCT_WIDTH-1:0] expected;
        integer cycles;
        begin
            @(negedge clk); a = av; b = bv; expected = $signed(a) * $signed(b); start = 1;
            @(negedge clk); start = 0;
            cycles = 0;
            while (!done && cycles < WIDTH + 3) begin @(negedge clk); cycles = cycles + 1; end
            if (!done || product !== expected) begin
                $display("FAIL WIDTH=%0d a=%0d b=%0d got=%0d expected=%0d", WIDTH, av, bv, product, expected);
                failures = failures + 1;
            end
        end
    endtask

    integer i;
    integer maximum;
    integer minimum;
    initial begin
        maximum = (1 << (WIDTH-1)) - 1;
        minimum = -(1 << (WIDTH-1));
        repeat (2) @(negedge clk);
        rst_n = 1;
        run_case(0, 0); run_case(maximum, 1); run_case(minimum, 1);
        run_case(-1, maximum); run_case(maximum, minimum); run_case(-1, -1);
        for (i = 0; i < 32; i = i + 1)
            run_case($random(seed), $random(seed));
        if (failures) $fatal(1, "booth failures=%0d", failures);
        $display("PASS booth WIDTH=%0d: corner plus 32 deterministic random cases", WIDTH);
        $finish;
    end
endmodule
