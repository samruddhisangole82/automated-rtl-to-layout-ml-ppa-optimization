module crossbar #(
    parameter DATA_WIDTH = 32
)(
    input wire [DATA_WIDTH-1:0] in0,
    input wire [DATA_WIDTH-1:0] in1,
    input wire [DATA_WIDTH-1:0] in2,
    input wire [DATA_WIDTH-1:0] in3,

    input wire [1:0] sel0,
    input wire [1:0] sel1,
    input wire [1:0] sel2,
    input wire [1:0] sel3,

    output reg [DATA_WIDTH-1:0] out0,
    output reg [DATA_WIDTH-1:0] out1,
    output reg [DATA_WIDTH-1:0] out2,
    output reg [DATA_WIDTH-1:0] out3
);

always @(*) begin
    case (sel0)
        2'd0: out0 = in0;
        2'd1: out0 = in1;
        2'd2: out0 = in2;
        2'd3: out0 = in3;
    endcase

    case (sel1)
        2'd0: out1 = in0;
        2'd1: out1 = in1;
        2'd2: out1 = in2;
        2'd3: out1 = in3;
    endcase

    case (sel2)
        2'd0: out2 = in0;
        2'd1: out2 = in1;
        2'd2: out2 = in2;
        2'd3: out2 = in3;
    endcase

    case (sel3)
        2'd0: out3 = in0;
        2'd1: out3 = in1;
        2'd2: out3 = in2;
        2'd3: out3 = in3;
    endcase
end

endmodule
