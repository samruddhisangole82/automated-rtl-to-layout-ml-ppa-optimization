module uart_tx #(
    parameter DATA_WIDTH = 8,
    parameter CLK_DIV_WIDTH = 16
)(
    input wire clk,
    input wire rst_n,
    input wire tx_start,
    input wire [DATA_WIDTH-1:0] tx_data,
    input wire [CLK_DIV_WIDTH-1:0] clk_div,

    output reg tx,
    output reg busy,
    output reg done
);

    localparam IDLE  = 2'd0;
    localparam START = 2'd1;
    localparam DATA  = 2'd2;
    localparam STOP  = 2'd3;

    reg [1:0] state;
    reg [DATA_WIDTH-1:0] shift_reg;
    reg [CLK_DIV_WIDTH-1:0] baud_count;
    reg [((DATA_WIDTH > 1) ? $clog2(DATA_WIDTH) : 1)-1:0] bit_count;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            shift_reg  <= {DATA_WIDTH{1'b0}};
            baud_count <= {CLK_DIV_WIDTH{1'b0}};
            bit_count  <= 0;
            tx         <= 1'b1;
            busy       <= 1'b0;
            done       <= 1'b0;
        end
        else begin
            done <= 1'b0;

            case (state)

                IDLE: begin
                    tx   <= 1'b1;
                    busy <= 1'b0;
                    baud_count <= 0;
                    bit_count <= 0;

                    if (tx_start) begin
                        shift_reg <= tx_data;
                        busy <= 1'b1;
                        tx <= 1'b0;
                        state <= START;
                    end
                end

                START: begin
                    busy <= 1'b1;

                    if (baud_count >= clk_div - 1'b1) begin
                        baud_count <= 0;
                        tx <= shift_reg[0];
                        state <= DATA;
                        bit_count <= 0;
                    end
                    else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                DATA: begin
                    busy <= 1'b1;

                    if (baud_count >= clk_div - 1'b1) begin
                        baud_count <= 0;

                        if (bit_count == DATA_WIDTH - 1) begin
                            tx <= 1'b1;
                            state <= STOP;
                        end
                        else begin
                            shift_reg <= shift_reg >> 1;
                            tx <= shift_reg[1];
                            bit_count <= bit_count + 1'b1;
                        end
                    end
                    else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                STOP: begin
                    busy <= 1'b1;

                    if (baud_count >= clk_div - 1'b1) begin
                        baud_count <= 0;
                        tx <= 1'b1;
                        busy <= 1'b0;
                        done <= 1'b1;
                        state <= IDLE;
                    end
                    else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                default: begin
                    state <= IDLE;
                    tx <= 1'b1;
                    busy <= 1'b0;
                end

            endcase
        end
    end

endmodule
