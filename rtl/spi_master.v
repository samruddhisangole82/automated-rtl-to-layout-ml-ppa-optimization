module spi_master #(
    parameter DATA_WIDTH = 8,
    parameter CLK_DIV_WIDTH = 16
)(
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire [DATA_WIDTH-1:0] tx_data,
    input wire miso,
    input wire [CLK_DIV_WIDTH-1:0] clk_div,

    output reg sclk,
    output reg mosi,
    output reg cs_n,
    output reg [DATA_WIDTH-1:0] rx_data,
    output reg busy,
    output reg done
);

    localparam IDLE = 2'd0;
    localparam TRANSFER = 2'd1;
    localparam FINISH = 2'd2;

    localparam BIT_COUNT_WIDTH =
        (DATA_WIDTH > 1) ? $clog2(DATA_WIDTH) : 1;

    reg [1:0] state;

    reg [DATA_WIDTH-1:0] tx_shift;
    reg [DATA_WIDTH-1:0] rx_shift;

    reg [CLK_DIV_WIDTH-1:0] baud_count;
    reg [BIT_COUNT_WIDTH-1:0] bit_count;
    reg sclk_phase;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            tx_shift   <= {DATA_WIDTH{1'b0}};
            rx_shift   <= {DATA_WIDTH{1'b0}};
            rx_data    <= {DATA_WIDTH{1'b0}};
            baud_count <= {CLK_DIV_WIDTH{1'b0}};
            bit_count  <= 0;
            sclk_phase <= 1'b0;

            sclk <= 1'b0;
            mosi <= 1'b0;
            cs_n <= 1'b1;
            busy <= 1'b0;
            done <= 1'b0;
        end
        else begin
            done <= 1'b0;

            case (state)

                IDLE: begin
                    sclk <= 1'b0;
                    cs_n <= 1'b1;
                    busy <= 1'b0;
                    baud_count <= 0;
                    bit_count <= 0;
                    sclk_phase <= 1'b0;

                    if (start) begin
                        tx_shift <= tx_data;
                        rx_shift <= {DATA_WIDTH{1'b0}};
                        mosi <= tx_data[DATA_WIDTH-1];
                        cs_n <= 1'b0;
                        busy <= 1'b1;
                        state <= TRANSFER;
                    end
                end

                TRANSFER: begin
                    busy <= 1'b1;
                    cs_n <= 1'b0;

                    if (baud_count >= clk_div - 1'b1) begin
                        baud_count <= 0;
                        sclk <= ~sclk;

                        if (!sclk_phase) begin
                            // Rising edge: sample MISO
                            rx_shift <=
                                {rx_shift[DATA_WIDTH-2:0], miso};

                            sclk_phase <= 1'b1;
                        end
                        else begin
                            // Falling edge: advance MOSI
                            sclk_phase <= 1'b0;

                            if (bit_count == DATA_WIDTH - 1) begin
                                rx_data <= rx_shift;
                                state <= FINISH;
                            end
                            else begin
                                tx_shift <= tx_shift << 1;
                                mosi <= tx_shift[DATA_WIDTH-2];
                                bit_count <= bit_count + 1'b1;
                            end
                        end
                    end
                    else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                FINISH: begin
                    sclk <= 1'b0;
                    cs_n <= 1'b1;
                    mosi <= 1'b0;
                    busy <= 1'b0;
                    done <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                    sclk <= 1'b0;
                    cs_n <= 1'b1;
                    busy <= 1'b0;
                end

            endcase
        end
    end

endmodule
