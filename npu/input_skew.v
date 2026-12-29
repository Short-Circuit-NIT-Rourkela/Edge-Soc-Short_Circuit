`timescale 1ns / 1ps

module input_skew #(
    parameter N = 4
)(
    input wire clk,
    input wire rst,
    input wire clear,

    input wire [N*8-1:0] data_in,
    input wire valid_in,

    output wire [N*8-1:0] data_out,
    output wire [N-1:0] valid_out
);

    genvar r;

    generate

        for (r = 0; r < N; r = r + 1)
        begin : ROW

            // Row 0 requires no delay
            if (r == 0)
            begin : NO_DELAY

                assign data_out[r*8 +: 8] =
                    data_in[r*8 +: 8];

                assign valid_out[r] =
                    valid_in && !rst && !clear;

            end

            // Other rows require r cycles of delay
            else
            begin : DELAY

                reg [7:0] data_pipe [0:r-1];

                reg valid_pipe [0:r-1];

                integer i;

                always @(posedge clk) begin

                    if (rst || clear) begin

                        for (i = 0; i < r; i = i + 1)
                        begin
                            data_pipe[i] <= 0;
                            valid_pipe[i] <= 0;
                        end

                    end

                    else begin

                        data_pipe[0] <=
                            data_in[r*8 +: 8];

                        valid_pipe[0] <= valid_in;

                        for (i = 1; i < r; i = i + 1)
                        begin

                            data_pipe[i] <=
                                data_pipe[i-1];

                            valid_pipe[i] <=
                                valid_pipe[i-1];

                        end
                    end
                end

                assign data_out[r*8 +: 8] =
                    data_pipe[r-1];

                assign valid_out[r] =
                    valid_pipe[r-1] &&
                    !rst && !clear;

            end
        end

    endgenerate

endmodule
