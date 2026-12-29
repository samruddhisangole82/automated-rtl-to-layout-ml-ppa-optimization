module sdram_controller #(
    parameter ADDR_WIDTH = 13,
    parameter DATA_WIDTH = 16,
    parameter REFRESH_WIDTH = 12
)(
    input wire clk,
    input wire rst_n,

    input wire req_valid,
    input wire req_write,
    input wire [ADDR_WIDTH-1:0] req_addr,
    input wire [DATA_WIDTH-1:0] req_wdata,

    input wire [DATA_WIDTH-1:0] sdram_rdata,
    input wire sdram_ready,

    output reg [ADDR_WIDTH-1:0] sdram_addr,
    output reg [DATA_WIDTH-1:0] sdram_wdata,
    output reg [2:0] sdram_cmd,
    output reg sdram_cke,
    output reg sdram_cs_n,
    output reg sdram_ras_n,
    output reg sdram_cas_n,
    output reg sdram_we_n,

    output reg [DATA_WIDTH-1:0] resp_rdata,
    output reg resp_valid,
    output reg busy,
    output reg done
);

    localparam CMD_NOP       = 3'b111;
    localparam CMD_ACTIVE    = 3'b011;
    localparam CMD_READ      = 3'b101;
    localparam CMD_WRITE     = 3'b100;
    localparam CMD_PRECHARGE = 3'b010;
    localparam CMD_REFRESH   = 3'b001;
    localparam CMD_MODE      = 3'b000;

    localparam STATE_WIDTH = 4;

    localparam INIT_POWERUP = 4'd0;
    localparam INIT_PRE     = 4'd1;
    localparam INIT_REF1    = 4'd2;
    localparam INIT_REF2    = 4'd3;
    localparam INIT_MODE    = 4'd4;
    localparam IDLE         = 4'd5;
    localparam ACTIVATE     = 4'd6;
    localparam ACCESS       = 4'd7;
    localparam WAIT_ACCESS  = 4'd8;
    localparam PRECHARGE    = 4'd9;
    localparam REFRESH      = 4'd10;

    reg [STATE_WIDTH-1:0] state;

    reg [ADDR_WIDTH-1:0] addr_reg;
    reg [DATA_WIDTH-1:0] data_reg;
    reg write_reg;

    reg [REFRESH_WIDTH-1:0] refresh_count;
    reg [REFRESH_WIDTH-1:0] refresh_limit;

    reg [3:0] wait_count;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= INIT_POWERUP;

            addr_reg      <= 0;
            data_reg      <= 0;
            write_reg     <= 0;

            refresh_count <= 0;
            refresh_limit <= {REFRESH_WIDTH{1'b1}};

            wait_count    <= 0;

            sdram_addr    <= 0;
            sdram_wdata   <= 0;
            sdram_cmd     <= CMD_NOP;

            sdram_cke     <= 1'b0;
            sdram_cs_n    <= 1'b0;
            sdram_ras_n   <= 1'b1;
            sdram_cas_n   <= 1'b1;
            sdram_we_n    <= 1'b1;

            resp_rdata    <= 0;
            resp_valid    <= 0;
            busy          <= 1'b1;
            done          <= 1'b0;
        end
        else begin
            // Default command: NOP
            sdram_cmd   <= CMD_NOP;
            sdram_ras_n <= 1'b1;
            sdram_cas_n <= 1'b1;
            sdram_we_n  <= 1'b1;

            resp_valid <= 1'b0;
            done       <= 1'b0;

            sdram_cke <= 1'b1;

            if (refresh_count != refresh_limit)
                refresh_count <= refresh_count + 1'b1;
            else
                refresh_count <= 0;

            case (state)

                INIT_POWERUP: begin
                    busy <= 1'b1;
                    wait_count <= wait_count + 1'b1;

                    if (&wait_count) begin
                        state <= INIT_PRE;
                    end
                end

                INIT_PRE: begin
                    sdram_cmd   <= CMD_PRECHARGE;
                    sdram_ras_n <= 1'b0;
                    sdram_we_n  <= 1'b0;
                    sdram_addr[10] <= 1'b1;

                    state <= INIT_REF1;
                end

                INIT_REF1: begin
                    sdram_cmd   <= CMD_REFRESH;
                    sdram_ras_n <= 1'b0;
                    sdram_cas_n <= 1'b0;

                    state <= INIT_REF2;
                end

                INIT_REF2: begin
                    sdram_cmd   <= CMD_REFRESH;
                    sdram_ras_n <= 1'b0;
                    sdram_cas_n <= 1'b0;

                    state <= INIT_MODE;
                end

                INIT_MODE: begin
                    sdram_cmd   <= CMD_MODE;
                    sdram_ras_n <= 1'b0;
                    sdram_cas_n <= 1'b0;
                    sdram_we_n  <= 1'b0;

                    sdram_addr <= 0;

                    state <= IDLE;
                    busy <= 1'b0;
                end

                IDLE: begin
                    busy <= 1'b0;

                    if (refresh_count == refresh_limit) begin
                        busy <= 1'b1;
                        state <= REFRESH;
                    end
                    else if (req_valid) begin
                        addr_reg  <= req_addr;
                        data_reg  <= req_wdata;
                        write_reg <= req_write;

                        busy <= 1'b1;
                        state <= ACTIVATE;
                    end
                end

                ACTIVATE: begin
                    sdram_cmd   <= CMD_ACTIVE;
                    sdram_ras_n <= 1'b0;

                    sdram_addr <= addr_reg;

                    state <= ACCESS;
                end

                ACCESS: begin
                    if (write_reg) begin
                        sdram_cmd   <= CMD_WRITE;
                        sdram_cas_n <= 1'b0;
                        sdram_we_n  <= 1'b0;

                        sdram_addr <= addr_reg;
                        sdram_wdata <= data_reg;
                    end
                    else begin
                        sdram_cmd   <= CMD_READ;
                        sdram_cas_n <= 1'b0;

                        sdram_addr <= addr_reg;
                    end

                    wait_count <= 0;
                    state <= WAIT_ACCESS;
                end

                WAIT_ACCESS: begin
                    wait_count <= wait_count + 1'b1;

                    if (sdram_ready || (&wait_count)) begin
                        if (!write_reg) begin
                            resp_rdata <= sdram_rdata;
                        end

                        resp_valid <= 1'b1;
                        done <= 1'b1;

                        state <= PRECHARGE;
                    end
                end

                PRECHARGE: begin
                    sdram_cmd   <= CMD_PRECHARGE;
                    sdram_ras_n <= 1'b0;
                    sdram_we_n  <= 1'b0;

                    sdram_addr[10] <= 1'b0;

                    state <= IDLE;
                    busy <= 1'b0;
                end

                REFRESH: begin
                    sdram_cmd   <= CMD_REFRESH;
                    sdram_ras_n <= 1'b0;
                    sdram_cas_n <= 1'b0;

                    refresh_count <= 0;

                    state <= IDLE;
                    busy <= 1'b0;
                end

                default: begin
                    state <= INIT_POWERUP;
                    busy <= 1'b1;
                end

            endcase
        end
    end

endmodule
