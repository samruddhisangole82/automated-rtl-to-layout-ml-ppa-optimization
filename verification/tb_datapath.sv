`timescale 1ns/1ps
module tb_datapath;
    reg [7:0] a, b;
    reg cin;
    wire [7:0] sum;
    wire cout;
    integer i;
    adder #(.WIDTH(8)) add8 (.*);

    reg [63:0] data_a, data_b;
    reg [3:0] op;
    wire [63:0] result;
    alu #(.WIDTH(64)) alu64 (.*);

    task automatic check_op(input [3:0] code, input [63:0] expected);
        begin
            op = code;
            #1;
            if (result !== expected)
                $fatal(1, "ALU op=%h got=%h expected=%h", op, result, expected);
        end
    endtask

    initial begin
        for (i = 0; i < 131072; i = i + 1) begin
            {a,b,cin} = i[16:0];
            #1;
            if ({cout,sum} !== a + b + cin)
                $fatal(1, "adder a=%d b=%d carry=%b", a,b,cin);
        end
        data_a = 64'h8000000000000001;
        data_b = 63;
        check_op(0, 64'h8000000000000040);
        check_op(1, 64'h7fffffffffffffc2);
        check_op(2, 1);
        check_op(3, 64'h800000000000003f);
        check_op(4, 64'h800000000000003e);
        check_op(5, 64'h8000000000000000);
        check_op(6, 1);
        check_op(7, 0);
        check_op(15, 0);
        data_a = 0;
        check_op(7, 1);
        $display("PASS exhaustive adder and 64-bit ALU vectors");
        $finish;
    end
endmodule
