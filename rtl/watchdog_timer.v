module watchdog_timer #(
    parameter WIDTH = 8
)(
    input wire clk,
    input wire rst_n,
    input wire enable,
    input wire kick,
    output reg timeout
);

    reg [WIDTH-1:0] counter;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            counter <= {WIDTH{1'b0}};
            timeout <= 1'b0;
        end
        else if (kick) begin
            counter <= {WIDTH{1'b0}};
            timeout <= 1'b0;
        end
        else if (enable && !timeout) begin
            if (&counter) begin
                timeout <= 1'b1;
            end
            else begin
                counter <= counter + 1'b1;
            end
        end
    end

endmodule
