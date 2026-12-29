module alu #(
    parameter WIDTH = 32
)(
    input  [WIDTH-1:0] data_a,
    input  [WIDTH-1:0] data_b,
    input  [3:0]       op,
    output reg [WIDTH-1:0] result
);

always @(*) begin

    case (op)

        4'b0000: result = data_a + data_b;                 // ADD
        4'b0001: result = data_a - data_b;                 // SUB
        4'b0010: result = data_a & data_b;                 // AND
        4'b0011: result = data_a | data_b;                 // OR
        4'b0100: result = data_a ^ data_b;                 // XOR
        4'b0101: result = data_a << data_b[5:0];           // SLL
        4'b0110: result = data_a >> data_b[5:0];           // SRL
        4'b0111: result = (data_a < data_b) ? 1'b1 : 1'b0; // SLT

        default: result = {WIDTH{1'b0}};

    endcase

end

endmodule
