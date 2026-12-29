`timescale 1ns/1ps
module tb_hamming_encoder_param;
    parameter DATA_WIDTH = 8;
    parameter CODE_WIDTH = DATA_WIDTH + $clog2(DATA_WIDTH + $clog2(DATA_WIDTH + 1) + 1);
    localparam PARITY_BITS = CODE_WIDTH - DATA_WIDTH;
    reg [DATA_WIDTH-1:0] data_in;
    wire [CODE_WIDTH-1:0] codeword;
    integer failures = 0;
    integer seed = 1735;
    hamming_encoder #(.DATA_WIDTH(DATA_WIDTH), .CODE_WIDTH(CODE_WIDTH)) dut (.*);
    task automatic check_flip(input integer flip);
        reg [CODE_WIDTH-1:0] received, corrected;
        reg [DATA_WIDTH-1:0] decoded;
        integer syndrome, p, position, data_index, parity;
        begin
            received = codeword ^ ({CODE_WIDTH{1'b0}} | ({{(CODE_WIDTH-1){1'b0}},1'b1} << flip));
            syndrome = 0;
            for (p = 0; p < PARITY_BITS; p = p + 1) begin
                parity = 0;
                for (position = 1; position <= CODE_WIDTH; position = position + 1)
                    if ((position & (1 << p)) != 0) parity = parity ^ received[position-1];
                if (parity) syndrome = syndrome | (1 << p);
            end
            corrected = received;
            if (syndrome > 0 && syndrome <= CODE_WIDTH) corrected[syndrome-1] = ~corrected[syndrome-1];
            decoded = 0; data_index = 0;
            for (position = 1; position <= CODE_WIDTH; position = position + 1)
                if ((position & (position - 1)) != 0) begin decoded[data_index] = corrected[position-1]; data_index = data_index + 1; end
            if (decoded !== data_in) begin
                $display("FAIL DATA_WIDTH=%0d data=%h flip=%0d decoded=%h", DATA_WIDTH, data_in, flip, decoded);
                failures = failures + 1;
            end
        end
    endtask
    integer i, flip;
    initial begin
        data_in = 0; #1;
        for (i = 0; i < 34; i = i + 1) begin
            if (i == 0) data_in = 0;
            else if (i == 1) data_in = {DATA_WIDTH{1'b1}};
            else data_in = $random(seed);
            #1;
            for (flip = 0; flip < CODE_WIDTH; flip = flip + 1) check_flip(flip);
        end
        if (failures) $fatal(1, "hamming failures=%0d", failures);
        $display("PASS hamming DATA_WIDTH=%0d: 34 vectors, every one-bit error corrected", DATA_WIDTH);
        $finish;
    end
endmodule
