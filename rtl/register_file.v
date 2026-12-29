module register_file #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH = 32
)(
    input  wire                  clk,

    input  wire                  we,
    input  wire [5:0]            waddr,
    input  wire [DATA_WIDTH-1:0] wdata,

    input  wire [5:0]            raddr1,
    input  wire [5:0]            raddr2,

    output reg  [DATA_WIDTH-1:0] rdata1,
    output reg  [DATA_WIDTH-1:0] rdata2
);

reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

always @(posedge clk) begin
    if (we && (waddr < DEPTH))
        mem[waddr] <= wdata;
end

always @(*) begin
    if (raddr1 < DEPTH)
        rdata1 = mem[raddr1];
    else
        rdata1 = {DATA_WIDTH{1'b0}};

    if (raddr2 < DEPTH)
        rdata2 = mem[raddr2];
    else
        rdata2 = {DATA_WIDTH{1'b0}};
end

endmodule
