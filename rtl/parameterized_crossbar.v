module parameterized_crossbar #(
    parameter NUM_PORTS = 4,
    parameter DATA_WIDTH = 8
)(
    input wire [NUM_PORTS*DATA_WIDTH-1:0] in_bus,
    input wire [NUM_PORTS*3-1:0] select_bus,
    output wire [NUM_PORTS*DATA_WIDTH-1:0] out_bus
);
    genvar g;
    generate
        for (g = 0; g < NUM_PORTS; g = g + 1) begin : output_ports
            reg [DATA_WIDTH-1:0] selected_data;
            integer j;
            always @(*) begin
                selected_data = {DATA_WIDTH{1'b0}};
                for (j = 0; j < NUM_PORTS; j = j + 1)
                    if (select_bus[g*3 +: 3] == j)
                        selected_data = in_bus[j*DATA_WIDTH +: DATA_WIDTH];
            end
            assign out_bus[g*DATA_WIDTH +: DATA_WIDTH] = selected_data;
        end
    endgenerate
endmodule
