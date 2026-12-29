`timescale 1ns / 1ps

module systolic_array #(
    parameter N = 4
)(
    input wire clk,
    input wire rst,

    input wire weight_load,

    // Flattened weight matrix
    input wire [N*N*8-1:0] weights,

    // Already-skewed activation inputs
    input wire [N*8-1:0] activations,
    input wire [N-1:0] activation_valid,

    // Column outputs
    output wire [N*32-1:0] results,
    output wire [N-1:0] result_valid
);

    // Horizontal connections
    wire signed [7:0]
        act [0:N-1][0:N];

    wire
        act_valid [0:N-1][0:N];

    // Vertical connections
    wire signed [31:0]
        psum [0:N][0:N-1];

    wire
        psum_valid [0:N][0:N-1];

    genvar r, c, i, j;

    generate

        // Left boundary: activation inputs
        for (i = 0; i < N; i = i + 1)
        begin : INPUTS

            assign act[i][0] =
                activations[i*8 +: 8];

            assign act_valid[i][0] =
                activation_valid[i];

        end

        // Instantiate N x N processing elements
        for (r = 0; r < N; r = r + 1)
        begin : ROW

            for (c = 0; c < N; c = c + 1)
            begin : COL

                pe PE (
                    .clk(clk),
                    .rst(rst),

                    .weight_load(weight_load),

                    .weight_in(
                        weights[(r*N+c)*8 +: 8]
                    ),

                    .act_in(act[r][c]),

                    .act_valid_in(
                        act_valid[r][c]
                    ),

                    .psum_in(psum[r][c]),

                    .psum_valid_in(
                        psum_valid[r][c]
                    ),

                    .act_out(act[r][c+1]),

                    .act_valid_out(
                        act_valid[r][c+1]
                    ),

                    .psum_out(psum[r+1][c]),

                    .psum_valid_out(
                        psum_valid[r+1][c]
                    )
                );

            end
        end

        // Top and bottom boundaries
        for (j = 0; j < N; j = j + 1)
        begin : BOUNDARY

            // Initial partial sum
            assign psum[0][j] = 32'sd0;

            assign psum_valid[0][j] =
                act_valid[0][j];

            // Final column output
            assign results[j*32 +: 32] =
                psum[N][j];

            assign result_valid[j] =
                psum_valid[N][j];

        end

    endgenerate

endmodule
