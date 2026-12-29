module array_multiplier #(
    parameter WIDTH = 8
)(
    input wire [WIDTH-1:0] a,
    input wire [WIDTH-1:0] b,
    output wire [2*WIDTH-1:0] product
);
    wire [2*WIDTH-1:0] partial [0:WIDTH-1];
    wire [2*WIDTH-1:0] sum [0:WIDTH];
    assign sum[0] = {2*WIDTH{1'b0}};
    genvar i;
    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : rows
            assign partial[i] = {{WIDTH{1'b0}}, (a & {WIDTH{b[i]}})} << i;
            assign sum[i+1] = sum[i] + partial[i];
        end
    endgenerate
    assign product = sum[WIDTH];
endmodule
