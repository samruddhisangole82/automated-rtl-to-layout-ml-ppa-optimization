module crc_generator #(
    parameter DATA_WIDTH = 8,
    parameter CRC_WIDTH = 16,
    parameter POLY = 16'h1021
)(
    input wire clk,
    input wire rst_n,
    input wire data_valid,
    input wire [DATA_WIDTH-1:0] data_in,
    output reg [CRC_WIDTH-1:0] crc_out
);

    integer i;
    reg [CRC_WIDTH-1:0] crc_next;

    always @(*) begin
        crc_next = crc_out;

        for (i = DATA_WIDTH - 1; i >= 0; i = i - 1) begin
            if (crc_next[CRC_WIDTH-1] ^ data_in[i])
                crc_next = (crc_next << 1) ^ POLY;
            else
                crc_next = crc_next << 1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            crc_out <= {CRC_WIDTH{1'b1}};
        else if (data_valid)
            crc_out <= crc_next;
    end

endmodule
