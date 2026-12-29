module booth_multiplier #(
    parameter WIDTH = 16,
    parameter PRODUCT_WIDTH = 2*WIDTH
)(
    input  wire                         clk,
    input  wire                         rst_n,
    input  wire                         start,
    input  wire signed [WIDTH-1:0]      a,
    input  wire signed [WIDTH-1:0]      b,
    output reg  signed [PRODUCT_WIDTH-1:0] product,
    output reg                          done,
    output reg                          busy
);
    localparam COUNT_WIDTH = (WIDTH < 2) ? 1 : $clog2(WIDTH + 1);
    reg signed [WIDTH:0] acc;
    reg signed [WIDTH:0] multiplicand;
    reg        [WIDTH-1:0] multiplier;
    reg q_minus1;
    reg [COUNT_WIDTH-1:0] count;
    localparam [COUNT_WIDTH-1:0] LAST_COUNT = WIDTH - 1;
    wire signed [WIDTH:0] acc_adjusted =
        ({multiplier[0], q_minus1} == 2'b01) ? acc + multiplicand :
        ({multiplier[0], q_minus1} == 2'b10) ? acc - multiplicand : acc;
    wire signed [(2*WIDTH)+1:0] shifted =
        $signed({acc_adjusted, multiplier, q_minus1}) >>> 1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            acc <= 0;
            multiplicand <= 0;
            multiplier <= 0;
            q_minus1 <= 0;
            count <= 0;
            product <= 0;
            done <= 0;
            busy <= 0;
        end else begin
            done <= 0;
            if (start && !busy) begin
                acc <= 0;
                multiplicand <= {a[WIDTH-1], a};
                multiplier <= b;
                q_minus1 <= 0;
                count <= 0;
                busy <= 1;
            end else if (busy) begin
                acc <= shifted[(2*WIDTH)+1:WIDTH+1];
                multiplier <= shifted[WIDTH:1];
                q_minus1 <= shifted[0];
                if (count == LAST_COUNT) begin
                    product <= {shifted[2*WIDTH:WIDTH+1], shifted[WIDTH:1]};
                    busy <= 0;
                    done <= 1;
                end else begin
                    count <= count + 1'b1;
                end
            end
        end
    end
endmodule
