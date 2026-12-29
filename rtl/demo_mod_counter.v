module demo_mod_counter (
    input wire clk,
    input wire rst_n,
    input wire en,
    output reg [31:0] count
);
    // Mixed-radix counter. The low digit wraps at 15 and carries to the high word.
    always @(posedge clk) begin
        if (!rst_n)
            count <= 32'b0;
        else if (en) begin
            if (count[3:0] == 4'd14) begin
                count[3:0] <= 4'b0;
                count[31:4] <= count[31:4] + 28'd1;
            end else
                count[3:0] <= count[3:0] + 4'd1;
        end
    end
endmodule
