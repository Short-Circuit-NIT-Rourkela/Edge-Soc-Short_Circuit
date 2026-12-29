`timescale 1ns / 1ps

module output_align #(
    parameter N = 4
)(
    input wire clk,
    input wire rst,
    input wire clear,

    input wire [N*32-1:0] data_in,
    input wire [N-1:0] valid_in,

    output wire [N*32-1:0] data_out,
    output wire valid_out
);

    wire [N-1:0] aligned_valid;

    genvar c;

    generate

        for (c = 0; c < N; c = c + 1)
        begin : COL

            localparam DELAY = N-1-c;

            if (DELAY == 0)
            begin : NO_DELAY

                assign data_out[c*32 +: 32] =
                    data_in[c*32 +: 32];

                assign aligned_valid[c] =
                    valid_in[c];

            end

            else
            begin : DELAY_LINE

                reg [31:0]
                    data_pipe [0:DELAY-1];

                reg
                    valid_pipe [0:DELAY-1];

                integer i;

                always @(posedge clk) begin

                    if (rst || clear) begin

                        for (i = 0; i < DELAY; i = i + 1)
                        begin
                            data_pipe[i] <= 0;
                            valid_pipe[i] <= 0;
                        end

                    end

                    else begin

                        data_pipe[0] <=
                            data_in[c*32 +: 32];

                        valid_pipe[0] <= valid_in[c];

                        for (i = 1; i < DELAY; i = i + 1)
                        begin

                            data_pipe[i] <=
                                data_pipe[i-1];

                            valid_pipe[i] <=
                                valid_pipe[i-1];

                        end
                    end
                end

                assign data_out[c*32 +: 32] =
                    data_pipe[DELAY-1];

                assign aligned_valid[c] =
                    valid_pipe[DELAY-1];

            end
        end

    endgenerate

    // Complete vector is valid when all lanes are valid
    assign valid_out =
        (&aligned_valid) && !rst && !clear;

endmodule