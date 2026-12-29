module mac #(
    parameter WIDTH = 32
)(
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire [WIDTH-1:0]     data_a,
    input  wire [WIDTH-1:0]     data_b,
    output reg  [2*WIDTH-1:0]   acc
);

wire [2*WIDTH-1:0] product;

assign product = data_a * data_b;

always @(posedge clk) begin
    if (!rst_n)
        acc <= {(2*WIDTH){1'b0}};
    else
        acc <= acc + product;
end

endmodule
