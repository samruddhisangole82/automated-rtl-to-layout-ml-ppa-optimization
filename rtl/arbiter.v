module arbiter #(
    parameter NUM_REQUESTS = 8,
    parameter PRIORITY_WIDTH = 3
)(
    input  wire [NUM_REQUESTS-1:0] req,
    input  wire [127:0] priority_in,
    input  wire enable,
    output reg grant_valid,
    output reg [4:0] grant_id
);

integer i;
reg found;
reg [PRIORITY_WIDTH-1:0] best_priority;
reg [4:0] best_id;

always @(*) begin
    found = 1'b0;
    best_priority = {PRIORITY_WIDTH{1'b0}};
    best_id = 5'b0;

    if (enable) begin
        for (i = 0; i < NUM_REQUESTS; i = i + 1) begin
            if (req[i]) begin
                if (!found ||
                    (priority_in[i*PRIORITY_WIDTH +: PRIORITY_WIDTH] >
                     best_priority)) begin
                    found = 1'b1;
                    best_priority =
                        priority_in[i*PRIORITY_WIDTH +: PRIORITY_WIDTH];
                    best_id = i;
                end
            end
        end
    end
end

always @(*) begin
    grant_valid = found;
    grant_id = best_id;
end

endmodule
