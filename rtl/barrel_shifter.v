module barrel_shifter #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] data_in,
    input  wire [5:0]       shift_amt,
    input  wire             direction,
    output wire [WIDTH-1:0] data_out
);

    assign data_out = direction ?
                      (data_in >> shift_amt) :
                      (data_in << shift_amt);

endmodule
