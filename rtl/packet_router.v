module packet_router #(
    parameter DATA_WIDTH = 32
)(
    input  wire [DATA_WIDTH-1:0] data0,
    input  wire [DATA_WIDTH-1:0] data1,
    input  wire [DATA_WIDTH-1:0] data2,
    input  wire [DATA_WIDTH-1:0] data3,

    input  wire [1:0] dest0,
    input  wire [1:0] dest1,
    input  wire [1:0] dest2,
    input  wire [1:0] dest3,

    input  wire valid0,
    input  wire valid1,
    input  wire valid2,
    input  wire valid3,

    output reg [DATA_WIDTH-1:0] out0,
    output reg [DATA_WIDTH-1:0] out1,
    output reg [DATA_WIDTH-1:0] out2,
    output reg [DATA_WIDTH-1:0] out3,

    output reg valid_out0,
    output reg valid_out1,
    output reg valid_out2,
    output reg valid_out3
);

always @(*) begin

    out0 = {DATA_WIDTH{1'b0}};
    out1 = {DATA_WIDTH{1'b0}};
    out2 = {DATA_WIDTH{1'b0}};
    out3 = {DATA_WIDTH{1'b0}};

    valid_out0 = 1'b0;
    valid_out1 = 1'b0;
    valid_out2 = 1'b0;
    valid_out3 = 1'b0;

    /*
     * Output 0 arbitration
     * Priority: input 0 > input 1 > input 2 > input 3
     */
    if (valid0 && dest0 == 2'd0) begin
        out0 = data0;
        valid_out0 = 1'b1;
    end
    else if (valid1 && dest1 == 2'd0) begin
        out0 = data1;
        valid_out0 = 1'b1;
    end
    else if (valid2 && dest2 == 2'd0) begin
        out0 = data2;
        valid_out0 = 1'b1;
    end
    else if (valid3 && dest3 == 2'd0) begin
        out0 = data3;
        valid_out0 = 1'b1;
    end

    /*
     * Output 1 arbitration
     */
    if (valid0 && dest0 == 2'd1) begin
        out1 = data0;
        valid_out1 = 1'b1;
    end
    else if (valid1 && dest1 == 2'd1) begin
        out1 = data1;
        valid_out1 = 1'b1;
    end
    else if (valid2 && dest2 == 2'd1) begin
        out1 = data2;
        valid_out1 = 1'b1;
    end
    else if (valid3 && dest3 == 2'd1) begin
        out1 = data3;
        valid_out1 = 1'b1;
    end

    /*
     * Output 2 arbitration
     */
    if (valid0 && dest0 == 2'd2) begin
        out2 = data0;
        valid_out2 = 1'b1;
    end
    else if (valid1 && dest1 == 2'd2) begin
        out2 = data1;
        valid_out2 = 1'b1;
    end
    else if (valid2 && dest2 == 2'd2) begin
        out2 = data2;
        valid_out2 = 1'b1;
    end
    else if (valid3 && dest3 == 2'd2) begin
        out2 = data3;
        valid_out2 = 1'b1;
    end

    /*
     * Output 3 arbitration
     */
    if (valid0 && dest0 == 2'd3) begin
        out3 = data0;
        valid_out3 = 1'b1;
    end
    else if (valid1 && dest1 == 2'd3) begin
        out3 = data1;
        valid_out3 = 1'b1;
    end
    else if (valid2 && dest2 == 2'd3) begin
        out3 = data2;
        valid_out3 = 1'b1;
    end
    else if (valid3 && dest3 == 2'd3) begin
        out3 = data3;
        valid_out3 = 1'b1;
    end

end

endmodule
