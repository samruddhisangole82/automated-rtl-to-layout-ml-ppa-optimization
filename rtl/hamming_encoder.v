module hamming_encoder #(
    parameter DATA_WIDTH = 8,
    parameter CODE_WIDTH = DATA_WIDTH + $clog2(DATA_WIDTH + $clog2(DATA_WIDTH + 1) + 1)
)(
    input  wire [DATA_WIDTH-1:0] data_in,
    output reg  [CODE_WIDTH-1:0] codeword
);
    function integer parity_count;
        input integer data_bits;
        integer parity_bits;
        begin
            parity_bits = 0;
            while ((1 << parity_bits) < (data_bits + parity_bits + 1))
                parity_bits = parity_bits + 1;
            parity_count = parity_bits;
        end
    endfunction

    localparam PARITY_BITS = parity_count(DATA_WIDTH);
    localparam EXPECTED_CODE_WIDTH = DATA_WIDTH + PARITY_BITS;
    integer pos;
    integer data_index;
    integer p;
    integer bit_index;
    reg parity_value;

    always @* begin
        codeword = {CODE_WIDTH{1'b0}};
        data_index = 0;
        for (pos = 1; pos <= CODE_WIDTH; pos = pos + 1) begin
            if ((pos & (pos - 1)) != 0) begin
                codeword[pos-1] = data_in[data_index];
                data_index = data_index + 1;
            end
        end
        for (p = 0; p < PARITY_BITS; p = p + 1) begin
            parity_value = 1'b0;
            for (bit_index = 1; bit_index <= CODE_WIDTH; bit_index = bit_index + 1)
                if (((bit_index & (1 << p)) != 0) && (bit_index != (1 << p)))
                    parity_value = parity_value ^ codeword[bit_index-1];
            codeword[(1 << p)-1] = parity_value;
        end
    end
endmodule
