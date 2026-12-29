`timescale 1ns/1ps
module tb_arbitration;
    parameter N = 4;
    parameter W = 2;
    reg [N-1:0] req;
    reg [127:0] priority_in;
    reg enable;
    wire grant_valid, valid;
    wire [4:0] grant_id;
    wire [5:0] index;
    integer mask, pattern, i, checks = 0;
    arbiter #(.NUM_REQUESTS(N), .PRIORITY_WIDTH(W)) dut (.*);
    priority_encoder #(.WIDTH(N)) encoder (.*);

    // Check the granted request against every competitor, independently
    // of the implementation's running maximum. Equal priority favors low ID.
    task automatic check(input bit active);
        integer j;
        begin
            enable = active;
            #1;
            if (valid !== (|req) || grant_valid !== (active && |req))
                $fatal(1, "valid mismatch req=%h active=%b", req, active);
            if (valid) begin
                if (req[index] !== 1'b1 || (req >> (index+1)) !== 0)
                    $fatal(1, "encoder req=%h index=%d", req, index);
            end else if (index !== 0) $fatal(1, "idle index");
            if (!grant_valid) begin
                if (grant_id !== 0) $fatal(1, "idle grant");
            end else begin
                if (req[grant_id] !== 1'b1) $fatal(1, "grant without request");
                for (j = 0; j < N; j = j + 1)
                    if (req[j] && (priority_in[j*W +: W] > priority_in[grant_id*W +: W] ||
                         (j < grant_id && priority_in[j*W +: W] == priority_in[grant_id*W +: W])))
                        $fatal(1, "req=%h grant=%d better=%d priorities=%h",
                               req, grant_id, j, priority_in);
            end
            checks = checks + 1;
        end
    endtask

    initial begin
        for (pattern = 0; pattern < (N == 4 ? 256 : 4); pattern = pattern + 1) begin
            priority_in = 0;
            if (N == 4) priority_in = pattern;
            else for (i = 0; i < N; i = i + 1)
                case (pattern)
                    0: priority_in[i*W +: W] = 0;
                    1: priority_in[i*W +: W] = i;
                    2: priority_in[i*W +: W] = N-1-i;
                    3: priority_in[i*W +: W] = i%3;
                endcase
            for (mask = 0; mask < (1 << N); mask = mask + 1) begin
                req = mask;
                check(0);
                check(1);
            end
        end
        $display("PASS arbiter and priority encoder N=%0d W=%0d checks=%0d", N, W, checks);
        $finish;
    end
endmodule
