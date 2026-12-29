`timescale 1ns / 1ps

module writeback_engine #(
    parameter ADDR_WIDTH = 12
)(
    input wire clk,
    input wire rst,

    input wire start,

    input wire [ADDR_WIDTH-1:0] output_base,

    input wire [15:0] num_words,

    output reg busy,
    output reg done,

    // Input from post-processing
    input wire [31:0] data_in,
    input wire data_valid,

    output wire data_ready,

    // SRAM write interface
    output wire wr_en,

    output reg [ADDR_WIDTH-1:0] wr_addr,

    output wire [31:0] wr_data,

    input wire wr_ready
);

    reg [15:0] remaining;

    assign wr_en =
        busy && data_valid && !rst;

    assign wr_data = data_in;

    assign data_ready =
        busy && wr_ready && !rst;


    always @(posedge clk) begin

        if (rst) begin

            busy <= 0;
            done <= 0;

            wr_addr <= 0;
            remaining <= 0;

        end

        else begin

            done <= 0;

            if (!busy) begin

                if (start) begin

                    wr_addr <= output_base;

                    remaining <= num_words;

                    if (num_words == 0)
                        done <= 1;

                    else
                        busy <= 1;

                end
            end

            else if (wr_en && wr_ready) begin

                if (remaining == 1) begin

                    remaining <= 0;

                    busy <= 0;
                    done <= 1;

                end

                else begin

                    remaining <= remaining - 1;

                    wr_addr <= wr_addr + 1;

                end
            end
        end
    end

endmodule
