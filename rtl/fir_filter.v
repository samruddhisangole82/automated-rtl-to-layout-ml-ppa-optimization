module fir_filter #(
    parameter NUM_TAPS = 4,
    parameter DATA_WIDTH = 8
)(
    input  wire                         clk,
    input  wire                         rst_n,
    input  wire signed [DATA_WIDTH-1:0]  sample_in,
    output reg  signed [DATA_WIDTH-1:0]  sample_out
);

    reg signed [DATA_WIDTH-1:0] samples [0:NUM_TAPS-1];

    reg signed [DATA_WIDTH-1:0] sum;
    integer i;

    always @(*) begin
        sum = {DATA_WIDTH{1'b0}};

        for (i = 0; i < NUM_TAPS; i = i + 1) begin
            sum = sum + samples[i] * (i + 1);
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sample_out <= {DATA_WIDTH{1'b0}};

            for (i = 0; i < NUM_TAPS; i = i + 1)
                samples[i] <= {DATA_WIDTH{1'b0}};
        end
        else begin
            for (i = NUM_TAPS-1; i > 0; i = i - 1)
                samples[i] <= samples[i-1];

            samples[0] <= sample_in;
            sample_out <= sum;
        end
    end

endmodule
