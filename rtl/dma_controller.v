module dma_controller #(
    parameter ADDR_WIDTH   = 16,
    parameter DATA_WIDTH   = 32,
    parameter LENGTH_WIDTH = 8
)(
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire                  start,
    input  wire [ADDR_WIDTH-1:0] src_addr,
    input  wire [ADDR_WIDTH-1:0] dst_addr,
    input  wire [LENGTH_WIDTH-1:0] transfer_length,

    input  wire [DATA_WIDTH-1:0] read_data,
    input  wire                  read_valid,
    input  wire                  write_ready,

    output reg                   read_req,
    output reg                   write_req,
    output reg [ADDR_WIDTH-1:0]  read_addr,
    output reg [ADDR_WIDTH-1:0]  write_addr,
    output reg [DATA_WIDTH-1:0]  write_data,

    output reg                   busy,
    output reg                   done
);

    localparam STATE_IDLE   = 2'd0;
    localparam STATE_READ   = 2'd1;
    localparam STATE_WRITE  = 2'd2;
    localparam STATE_UPDATE = 2'd3;

    reg [1:0] state;

    reg [ADDR_WIDTH-1:0] src_ptr;
    reg [ADDR_WIDTH-1:0] dst_ptr;

    reg [LENGTH_WIDTH-1:0] remaining;

    reg [DATA_WIDTH-1:0] data_buffer;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= STATE_IDLE;

            src_ptr      <= {ADDR_WIDTH{1'b0}};
            dst_ptr      <= {ADDR_WIDTH{1'b0}};
            remaining    <= {LENGTH_WIDTH{1'b0}};
            data_buffer  <= {DATA_WIDTH{1'b0}};

            read_req     <= 1'b0;
            write_req    <= 1'b0;

            read_addr    <= {ADDR_WIDTH{1'b0}};
            write_addr   <= {ADDR_WIDTH{1'b0}};
            write_data   <= {DATA_WIDTH{1'b0}};

            busy         <= 1'b0;
            done         <= 1'b0;
        end
        else begin
            read_req  <= 1'b0;
            write_req <= 1'b0;
            done      <= 1'b0;

            case (state)

                STATE_IDLE: begin
                    busy <= 1'b0;

                    if (start && (transfer_length != 0)) begin
                        src_ptr   <= src_addr;
                        dst_ptr   <= dst_addr;
                        remaining <= transfer_length;
                        busy      <= 1'b1;
                        state     <= STATE_READ;
                    end
                end

                STATE_READ: begin
                    busy      <= 1'b1;
                    read_req  <= 1'b1;
                    read_addr <= src_ptr;

                    if (read_valid) begin
                        data_buffer <= read_data;
                        state       <= STATE_WRITE;
                    end
                end

                STATE_WRITE: begin
                    busy       <= 1'b1;
                    write_req  <= 1'b1;
                    write_addr <= dst_ptr;
                    write_data <= data_buffer;

                    if (write_ready) begin
                        state <= STATE_UPDATE;
                    end
                end

                STATE_UPDATE: begin
                    busy   <= 1'b1;

                    src_ptr <= src_ptr + 1'b1;
                    dst_ptr <= dst_ptr + 1'b1;

                    if (remaining == 1) begin
                        remaining <= 0;
                        busy      <= 1'b0;
                        done      <= 1'b1;
                        state     <= STATE_IDLE;
                    end
                    else begin
                        remaining <= remaining - 1'b1;
                        state     <= STATE_READ;
                    end
                end

                default: begin
                    state <= STATE_IDLE;
                    busy  <= 1'b0;
                end

            endcase
        end
    end

endmodule
