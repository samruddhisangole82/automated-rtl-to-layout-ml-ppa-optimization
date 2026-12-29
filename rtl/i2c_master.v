module i2c_master #(
    parameter DATA_WIDTH = 8,
    parameter CLK_DIV_WIDTH = 16
)(
    input wire clk,
    input wire rst_n,

    input wire start,
    input wire [6:0] slave_addr,
    input wire rw,
    input wire [DATA_WIDTH-1:0] tx_data,
    input wire sda_in,
    input wire [CLK_DIV_WIDTH-1:0] clk_div,

    output reg scl,
    output reg sda_out,
    output reg sda_oe,

    output reg [DATA_WIDTH-1:0] rx_data,
    output reg busy,
    output reg done,
    output reg ack_error
);

    localparam IDLE    = 3'd0;
    localparam START   = 3'd1;
    localparam ADDRESS = 3'd2;
    localparam ADDR_ACK = 3'd3;
    localparam DATA    = 3'd4;
    localparam DATA_ACK = 3'd5;
    localparam STOP    = 3'd6;

    localparam BIT_COUNT_WIDTH =
        (DATA_WIDTH > 1) ? $clog2(DATA_WIDTH) : 1;

    reg [2:0] state;
    reg [7:0] address_shift;
    reg [DATA_WIDTH-1:0] tx_shift;
    reg [DATA_WIDTH-1:0] rx_shift;

    reg [BIT_COUNT_WIDTH-1:0] bit_count;
    reg [CLK_DIV_WIDTH-1:0] baud_count;
    reg phase;

    wire baud_tick;

    assign baud_tick = (baud_count >= clk_div - 1'b1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= IDLE;
            address_shift <= 0;
            tx_shift      <= 0;
            rx_shift      <= 0;
            rx_data       <= 0;
            bit_count     <= 0;
            baud_count    <= 0;
            phase         <= 0;

            scl           <= 1'b1;
            sda_out       <= 1'b1;
            sda_oe        <= 1'b0;
            busy          <= 1'b0;
            done          <= 1'b0;
            ack_error     <= 1'b0;
        end
        else begin
            done <= 1'b0;

            if (state == IDLE) begin
                scl        <= 1'b1;
                sda_out    <= 1'b1;
                sda_oe     <= 1'b0;
                busy       <= 1'b0;
                baud_count <= 0;
                phase      <= 0;
                bit_count  <= 0;

                if (start) begin
                    address_shift <= {slave_addr, rw};
                    tx_shift      <= tx_data;
                    rx_shift      <= 0;
                    ack_error     <= 0;
                    busy          <= 1'b1;
                    sda_oe        <= 1'b1;
                    state         <= START;
                end
            end
            else begin
                busy <= 1'b1;

                if (baud_tick) begin
                    baud_count <= 0;
                    phase <= ~phase;

                    if (!phase) begin
                        // SCL goes low: update SDA
                        scl <= 1'b0;

                        case (state)

                            START: begin
                                sda_out <= 1'b0;
                                sda_oe  <= 1'b1;
                                bit_count <= 0;
                                state <= ADDRESS;
                            end

                            ADDRESS: begin
                                sda_out <= address_shift[7];
                                address_shift <=
                                    {address_shift[6:0], 1'b0};

                                if (bit_count == 7) begin
                                    bit_count <= 0;
                                    sda_oe <= 1'b0;
                                    state <= ADDR_ACK;
                                end
                                else begin
                                    bit_count <= bit_count + 1'b1;
                                end
                            end

                            ADDR_ACK: begin
                                sda_oe <= 1'b1;
                                ack_error <= sda_in;

                                if (rw) begin
                                    sda_oe <= 1'b0;
                                end
                                else begin
                                    sda_out <= tx_shift[DATA_WIDTH-1];
                                    sda_oe <= 1'b1;
                                end

                                bit_count <= 0;
                                state <= DATA;
                            end

                            DATA: begin
                                if (rw) begin
                                    sda_oe <= 1'b0;
                                end
                                else begin
                                    sda_out <= tx_shift[DATA_WIDTH-1];
                                    tx_shift <=
                                        {tx_shift[DATA_WIDTH-2:0], 1'b0};
                                end

                                if (bit_count == DATA_WIDTH-1) begin
                                    bit_count <= 0;
                                    sda_oe <= 1'b0;
                                    state <= DATA_ACK;
                                end
                                else begin
                                    bit_count <= bit_count + 1'b1;
                                end
                            end

                            DATA_ACK: begin
                                if (rw) begin
                                    rx_data <= rx_shift;
                                    ack_error <= 1'b0;
                                end
                                else begin
                                    ack_error <= sda_in;
                                end

                                sda_oe <= 1'b1;
                                sda_out <= 1'b1;
                                state <= STOP;
                            end

                            STOP: begin
                                sda_out <= 1'b0;
                                sda_oe <= 1'b1;
                                state <= IDLE;
                                busy <= 1'b0;
                                done <= 1'b1;
                            end

                            default: begin
                                state <= IDLE;
                            end

                        endcase
                    end
                    else begin
                        // SCL goes high: sample received data
                        scl <= 1'b1;

                        if ((state == DATA) && rw) begin
                            rx_shift <=
                                {rx_shift[DATA_WIDTH-2:0], sda_in};
                        end

                        if (state == STOP) begin
                            sda_out <= 1'b1;
                            sda_oe <= 1'b1;
                        end
                    end
                end
                else begin
                    baud_count <= baud_count + 1'b1;
                end
            end
        end
    end

endmodule
