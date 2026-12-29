module multiplier #(
    parameter WIDTH = 16
)(
    input  [WIDTH-1:0] data_a,
    input  [WIDTH-1:0] data_b,
    output [2*WIDTH-1:0] product
);

assign product = data_a * data_b;

endmodule
