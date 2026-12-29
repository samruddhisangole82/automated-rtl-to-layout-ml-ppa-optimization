module pipelined_mac #(
    parameter WIDTH = 16
)(
    input wire clk,
    input wire rst_n,
    input wire enable,
    input wire clear,
    input wire [WIDTH-1:0] a,
    input wire [WIDTH-1:0] b,
    output reg [2*WIDTH-1:0] result
);
    reg [2*WIDTH-1:0] product_reg;
    wire [2*WIDTH-1:0] product_comb = a * b;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            product_reg <= {2*WIDTH{1'b0}};
            result <= {2*WIDTH{1'b0}};
        end else if (clear) begin
            product_reg <= {2*WIDTH{1'b0}};
            result <= {2*WIDTH{1'b0}};
        end else if (enable) begin
            product_reg <= product_comb;
            result <= result + product_reg;
        end
    end
endmodule
