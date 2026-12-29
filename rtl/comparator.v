module comparator #(
    parameter WIDTH = 32
)(
    input  wire             [WIDTH-1:0] data_a,
    input  wire             [WIDTH-1:0] data_b,
    output reg              greater,
    output reg              equal,
    output reg              less
);

always @(*) begin

    greater = 1'b0;
    equal   = 1'b0;
    less    = 1'b0;

    if (data_a > data_b)
        greater = 1'b1;
    else if (data_a == data_b)
        equal = 1'b1;
    else
        less = 1'b1;

end

endmodule
