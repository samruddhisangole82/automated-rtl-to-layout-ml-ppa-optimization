module async_fifo #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH = 16
)(
    input  wire                  wr_clk,
    input  wire                  rd_clk,
    input  wire                  rst_n,

    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] wr_data,
    output reg                   full,

    input  wire                  rd_en,
    output reg  [DATA_WIDTH-1:0] rd_data,
    output reg                   empty
);

localparam ADDR_WIDTH =
    (DEPTH > 1) ? $clog2(DEPTH) : 1;

reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

reg [ADDR_WIDTH:0] wr_ptr;
reg [ADDR_WIDTH:0] rd_ptr;

wire [ADDR_WIDTH-1:0] wr_index;
wire [ADDR_WIDTH-1:0] rd_index;

assign wr_index = wr_ptr[ADDR_WIDTH-1:0];
assign rd_index = rd_ptr[ADDR_WIDTH-1:0];

always @(posedge wr_clk or negedge rst_n) begin
    if (!rst_n) begin
        wr_ptr <= 0;
        full   <= 1'b0;
    end
    else begin
        if (wr_en && !full) begin
            mem[wr_index] <= wr_data;
            wr_ptr <= wr_ptr + 1'b1;
        end

        if ((wr_ptr[ADDR_WIDTH] != rd_ptr[ADDR_WIDTH]) &&
            (wr_ptr[ADDR_WIDTH-1:0] == rd_ptr[ADDR_WIDTH-1:0])) begin
            full <= 1'b1;
        end
        else begin
            full <= 1'b0;
        end
    end
end

always @(posedge rd_clk or negedge rst_n) begin
    if (!rst_n) begin
        rd_ptr  <= 0;
        rd_data <= {DATA_WIDTH{1'b0}};
        empty   <= 1'b1;
    end
    else begin
        if (rd_en && !empty) begin
            rd_data <= mem[rd_index];
            rd_ptr <= rd_ptr + 1'b1;
        end

        if (wr_ptr == rd_ptr) begin
            empty <= 1'b1;
        end
        else begin
            empty <= 1'b0;
        end
    end
end

endmodule
