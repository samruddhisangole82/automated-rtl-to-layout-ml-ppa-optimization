`timescale 1ns/1ps
module tb_wallace_multiplier_param;
    parameter WIDTH = 8;
    localparam PRODUCT_WIDTH = 2*WIDTH;
    reg [WIDTH-1:0] a, b;
    wire [PRODUCT_WIDTH-1:0] product;
    integer failures = 0;
    integer seed = 1734;
    wallace_multiplier #(.WIDTH(WIDTH), .PRODUCT_WIDTH(PRODUCT_WIDTH)) dut (.*);
    task automatic check_case(input integer av, input integer bv);
        reg [PRODUCT_WIDTH-1:0] expected;
        begin
            a = av; b = bv; #1; expected = a * b;
            if (product !== expected) begin
                $display("FAIL WIDTH=%0d a=%0d b=%0d got=%0d expected=%0d", WIDTH, a, b, product, expected);
                failures = failures + 1;
            end
        end
    endtask
    integer i;
    integer maximum;
    initial begin
        maximum = (1 << WIDTH) - 1;
        check_case(0, 0); check_case(maximum, 1); check_case(maximum, maximum);
        check_case(1, maximum); check_case(37, 19);
        for (i = 0; i < 100; i = i + 1) check_case($random(seed), $random(seed));
        if (failures) $fatal(1, "wallace failures=%0d", failures);
        $display("PASS wallace WIDTH=%0d: corner plus 100 deterministic random cases", WIDTH);
        $finish;
    end
endmodule
