`timescale 1ns/1ps

module accum_buffer #(
    parameter N = 4,
    parameter DEPTH = 4,

    parameter ADDR_WIDTH =
        (DEPTH <= 1) ? 1 : $clog2(DEPTH)
)(
    input wire clk,
    input wire rst,

    input wire wr_valid,
    input wire first_tile,

    input wire [ADDR_WIDTH-1:0] wr_addr,

    input wire [N*32-1:0] partial_in,

    input wire [ADDR_WIDTH-1:0] rd_addr,

    output wire [N*32-1:0] result_out
);

    // Accumulation memory
    reg [N*32-1:0] buffer [0:DEPTH-1];

    integer i, c;

    always @(posedge clk) begin

        if (rst) begin

            for (i = 0; i < DEPTH; i = i + 1)

                buffer[i] <= 0;

        end

        else if (wr_valid) begin

            if (first_tile) begin

                // Initialize output vector
                buffer[wr_addr] <= partial_in;

            end

            else begin

                // Independent lane accumulation
                for (c = 0; c < N; c = c + 1)
                begin

                    buffer[wr_addr][c*32 +: 32] <=

                        buffer[wr_addr][c*32 +: 32] +

                        partial_in[c*32 +: 32];

                end
            end
        end
    end

    // Asynchronous read
    assign result_out = buffer[rd_addr];

endmodule