module cascaded_priority #(
parameter WIDTH = 16,
parameter GROUP_SIZE = 4,
parameter INDEX_WIDTH = 4
)(
input  wire [WIDTH-1:0] request,
output reg  [WIDTH-1:0] grant,
output reg              grant_valid,
output reg  [INDEX_WIDTH-1:0] grant_index
);


localparam GROUPS = WIDTH / GROUP_SIZE;

localparam LANE_WIDTH =
    (GROUP_SIZE <= 2) ? 1 :
    (GROUP_SIZE <= 4) ? 2 :
    (GROUP_SIZE <= 8) ? 3 : 4;

reg [GROUPS-1:0] group_valid;
reg [LANE_WIDTH-1:0] group_index [0:GROUPS-1];

integer g;
integer i;

always @(*) begin
    group_valid = {GROUPS{1'b0}};

    for (g = 0; g < GROUPS; g = g + 1) begin
        group_index[g] = {LANE_WIDTH{1'b0}};

        for (i = 0; i < GROUP_SIZE; i = i + 1) begin
            if (request[g*GROUP_SIZE+i] && !group_valid[g]) begin
                group_valid[g] = 1'b1;
                group_index[g] = i;
            end
        end
    end
end

always @(*) begin
    grant       = {WIDTH{1'b0}};
    grant_valid = 1'b0;
    grant_index = {INDEX_WIDTH{1'b0}};

    for (g = 0; g < GROUPS; g = g + 1) begin
        if (group_valid[g] && !grant_valid) begin
            grant_valid = 1'b1;
            grant_index = g * GROUP_SIZE + group_index[g];
            grant[grant_index] = 1'b1;
        end
    end
end

endmodule
