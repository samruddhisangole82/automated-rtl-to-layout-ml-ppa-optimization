module cache_controller #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 32,
    parameter NUM_LINES  = 16
)(
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire                  req_valid,
    input  wire                  req_write,
    input  wire [ADDR_WIDTH-1:0] req_addr,
    input  wire [DATA_WIDTH-1:0] req_wdata,

    output reg                   resp_valid,
    output reg  [DATA_WIDTH-1:0] resp_rdata,
    output reg                   resp_hit
);

    localparam INDEX_WIDTH = $clog2(NUM_LINES);
    localparam TAG_WIDTH   = ADDR_WIDTH - INDEX_WIDTH;

    reg [DATA_WIDTH-1:0] data_mem [0:NUM_LINES-1];
    reg [TAG_WIDTH-1:0]  tag_mem  [0:NUM_LINES-1];
    reg                  valid_mem[0:NUM_LINES-1];

    wire [INDEX_WIDTH-1:0] index;
    wire [TAG_WIDTH-1:0]   tag;

    assign index = req_addr[INDEX_WIDTH-1:0];
    assign tag   = req_addr[ADDR_WIDTH-1:INDEX_WIDTH];

    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            resp_valid <= 1'b0;
            resp_rdata <= {DATA_WIDTH{1'b0}};
            resp_hit   <= 1'b0;

            for (i = 0; i < NUM_LINES; i = i + 1) begin
                valid_mem[i] <= 1'b0;
                data_mem[i]  <= {DATA_WIDTH{1'b0}};
                tag_mem[i]   <= {TAG_WIDTH{1'b0}};
            end
        end
        else begin
            resp_valid <= 1'b0;
            resp_hit   <= 1'b0;

            if (req_valid) begin
                resp_valid <= 1'b1;

                if (valid_mem[index] && (tag_mem[index] == tag)) begin
                    resp_hit   <= 1'b1;
                    resp_rdata <= data_mem[index];

                    if (req_write) begin
                        data_mem[index] <= req_wdata;
                    end
                end
                else begin
                    resp_hit   <= 1'b0;
                    resp_rdata <= {DATA_WIDTH{1'b0}};

                    if (req_write) begin
                        valid_mem[index] <= 1'b1;
                        tag_mem[index]   <= tag;
                        data_mem[index]  <= req_wdata;
                    end
                end
            end
        end
    end

endmodule
