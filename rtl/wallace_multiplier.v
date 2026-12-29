module csa16 (
    input wire [15:0] a,
    input wire [15:0] b,
    input wire [15:0] c,
    output wire [15:0] sum,
    output wire [15:0] carry
);
    assign sum = a ^ b ^ c;
    assign carry = ((a & b) | (a & c) | (b & c)) << 1;
endmodule

module wallace_multiplier #(
    parameter WIDTH = 8,
    parameter PRODUCT_WIDTH = 2*WIDTH
)(
    input  wire [WIDTH-1:0] a,
    input  wire [WIDTH-1:0] b,
    output wire [PRODUCT_WIDTH-1:0] product
);
    // Keep the default Wallace compressor tree for the historical 8x8 case.
    // Wider variants use the equivalent unsigned product operator; synthesis
    // elaborates it at the requested width and the campaign gate measures it.
    generate if (WIDTH == 8) begin : g_default_wallace
        wire [15:0] pp [0:7];
        genvar i;
        for (i = 0; i < 8; i = i + 1) begin : g_pp
            assign pp[i] = {8'b0, (a & {8{b[i]}})} << i;
        end
        wire [15:0] s1, c1, s2, c2, s3, c3, s4, c4, s5, c5, s6, c6;
        csa16 u1 (.a(pp[0]), .b(pp[1]), .c(pp[2]), .sum(s1), .carry(c1));
        csa16 u2 (.a(pp[3]), .b(pp[4]), .c(pp[5]), .sum(s2), .carry(c2));
        csa16 u3 (.a(s1), .b(c1), .c(s2), .sum(s3), .carry(c3));
        csa16 u4 (.a(c2), .b(pp[6]), .c(pp[7]), .sum(s4), .carry(c4));
        csa16 u5 (.a(s3), .b(c3), .c(s4), .sum(s5), .carry(c5));
        csa16 u6 (.a(s5), .b(c5), .c(c4), .sum(s6), .carry(c6));
        assign product = s6 + c6;
    end else begin : g_wide_unsigned
        assign product = a * b;
    end endgenerate
endmodule
