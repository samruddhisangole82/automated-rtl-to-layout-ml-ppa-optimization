module axi_lite_slave #(
    parameter ADDR_WIDTH = 12,
    parameter DATA_WIDTH = 32,
    parameter NUM_REGS = 8
)(
    input wire clk,
    input wire rst_n,

    // Write address channel
    input wire [ADDR_WIDTH-1:0] s_awaddr,
    input wire s_awvalid,
    output reg s_awready,

    // Write data channel
    input wire [DATA_WIDTH-1:0] s_wdata,
    input wire [DATA_WIDTH/8-1:0] s_wstrb,
    input wire s_wvalid,
    output reg s_wready,

    // Write response channel
    output reg [1:0] s_bresp,
    output reg s_bvalid,
    input wire s_bready,

    // Read address channel
    input wire [ADDR_WIDTH-1:0] s_araddr,
    input wire s_arvalid,
    output reg s_arready,

    // Read data channel
    output reg [DATA_WIDTH-1:0] s_rdata,
    output reg [1:0] s_rresp,
    output reg s_rvalid,
    input wire s_rready
);

    localparam STRB_WIDTH = DATA_WIDTH / 8;
    localparam REG_INDEX_WIDTH =
        (NUM_REGS > 1) ? $clog2(NUM_REGS) : 1;

    reg [DATA_WIDTH-1:0] reg_bank [0:NUM_REGS-1];

    reg [ADDR_WIDTH-1:0] write_addr_reg;
    reg [ADDR_WIDTH-1:0] read_addr_reg;

    reg write_addr_saved;
    reg write_data_saved;

    reg [DATA_WIDTH-1:0] write_data_reg;
    reg [STRB_WIDTH-1:0] write_strb_reg;

    reg [REG_INDEX_WIDTH-1:0] write_index;
    reg [REG_INDEX_WIDTH-1:0] read_index;

    integer i;
    integer b;

    always @(*) begin
        write_index =
            (write_addr_reg >> 2) % NUM_REGS;

        read_index =
            (read_addr_reg >> 2) % NUM_REGS;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s_awready <= 1'b0;
            s_wready  <= 1'b0;
            s_bresp   <= 2'b00;
            s_bvalid  <= 1'b0;

            s_arready <= 1'b0;
            s_rdata   <= 0;
            s_rresp   <= 2'b00;
            s_rvalid  <= 1'b0;

            write_addr_reg <= 0;
            read_addr_reg  <= 0;
            write_addr_saved <= 1'b0;
            write_data_saved <= 1'b0;

            write_data_reg <= 0;
            write_strb_reg <= 0;

            for (i = 0; i < NUM_REGS; i = i + 1)
                reg_bank[i] <= 0;
        end
        else begin
            // Write address handshake
            if (!write_addr_saved && s_awvalid) begin
                write_addr_reg <= s_awaddr;
                write_addr_saved <= 1'b1;
                s_awready <= 1'b1;
            end
            else begin
                s_awready <= 1'b0;
            end

            // Write data handshake
            if (!write_data_saved && s_wvalid) begin
                write_data_reg <= s_wdata;
                write_strb_reg <= s_wstrb;
                write_data_saved <= 1'b1;
                s_wready <= 1'b1;
            end
            else begin
                s_wready <= 1'b0;
            end

            // Commit write after both address and data arrive
            if (write_addr_saved && write_data_saved &&
                !s_bvalid) begin

                for (b = 0; b < STRB_WIDTH; b = b + 1) begin
                    if (write_strb_reg[b]) begin
                        reg_bank[write_index][8*b +: 8]
                            <= write_data_reg[8*b +: 8];
                    end
                end

                s_bvalid <= 1'b1;
                s_bresp <= 2'b00;

                write_addr_saved <= 1'b0;
                write_data_saved <= 1'b0;
            end

            if (s_bvalid && s_bready)
                s_bvalid <= 1'b0;

            // Read address handshake
            if (!s_rvalid && s_arvalid) begin
                read_addr_reg <= s_araddr;
                s_arready <= 1'b1;

                s_rdata <=
                    reg_bank[(s_araddr >> 2) % NUM_REGS];

                s_rresp <= 2'b00;
                s_rvalid <= 1'b1;
            end
            else begin
                s_arready <= 1'b0;
            end

            if (s_rvalid && s_rready)
                s_rvalid <= 1'b0;
        end
    end

endmodule
