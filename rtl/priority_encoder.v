module priority_encoder #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] req,
    output reg              valid,
    output reg [5:0]        index
);

integer i;

always @(*) begin
    valid = 1'b0;
    index = 6'd0;

    for (i = WIDTH-1; i >= 0; i = i - 1) begin
        if (req[i] && !valid) begin
            valid = 1'b1;
            index = i;
        end
    end
end

endmodule
