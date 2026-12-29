`timescale 1ns / 1ps

module npu_tile_controller #(
    parameter ADDR_WIDTH = 12
)(
    input wire clk,
    input wire rst,

    // External configuration
    input wire start,

    input wire [ADDR_WIDTH-1:0] weight_base,
    input wire [ADDR_WIDTH-1:0] act_base,

    input wire [15:0] num_k_tiles,
    input wire [2:0] num_vectors,

    output wire busy,
    output reg done,
    output reg error,

    // SRAM engine interface
    output wire engine_start,
    input wire engine_busy,

    output reg [ADDR_WIDTH-1:0] engine_w_base,
    output reg [ADDR_WIDTH-1:0] engine_a_base,

    output wire [15:0] engine_num_vectors,

    // Datapath result interface
    input wire result_valid,

    // Accumulation buffer interface
    output wire accum_wr_valid,
    output wire first_tile,
    output wire [1:0] accum_wr_addr
);

    localparam IDLE         = 3'd0;
    localparam START_TILE   = 3'd1;
    localparam WAIT_RESULTS = 3'd2;
    localparam NEXT_TILE    = 3'd3;
    localparam DONE         = 3'd4;

    reg [2:0] state;

    reg [15:0] tile_index;
    reg [15:0] total_tiles;

    reg [2:0] vector_count;
    reg [2:0] output_count;

    assign busy = (state != IDLE);

    assign engine_start =
        (state == START_TILE) &&
        !engine_busy && !rst;

    assign engine_num_vectors =
        {13'd0, vector_count};

    assign accum_wr_valid =
        (state == WAIT_RESULTS) &&
        result_valid && !rst;

    assign first_tile =
        (tile_index == 0);

    assign accum_wr_addr =
        output_count[1:0];


    always @(posedge clk) begin

        if (rst) begin

            state <= IDLE;

            tile_index <= 0;
            total_tiles <= 0;

            vector_count <= 0;
            output_count <= 0;

            engine_w_base <= 0;
            engine_a_base <= 0;

            done <= 0;
            error <= 0;

        end

        else begin

            done <= 0;

            case (state)

                IDLE: begin

                    if (start) begin

                        error <= 0;

                        if (
                            num_vectors == 0 ||
                            num_vectors > 4 ||
                            num_k_tiles == 0
                        )
                        begin

                            error <= 1;
                            done <= 1;

                        end

                        else begin

                            total_tiles <= num_k_tiles;

                            vector_count <= num_vectors;

                            tile_index <= 0;
                            output_count <= 0;

                            engine_w_base <= weight_base;

                            engine_a_base <= act_base;

                            state <= START_TILE;

                        end
                    end
                end


                START_TILE: begin

                    if (!engine_busy) begin

                        output_count <= 0;

                        state <= WAIT_RESULTS;

                    end
                end


                WAIT_RESULTS: begin

                    if (result_valid) begin

                        if (output_count ==
                            vector_count - 1)
                        begin

                            if (tile_index ==
                                total_tiles - 1)

                                state <= DONE;

                            else

                                state <= NEXT_TILE;

                        end

                        else

                            output_count <=
                                output_count + 1;

                    end
                end


                NEXT_TILE: begin

                    tile_index <= tile_index + 1;

                    engine_w_base <=
                        engine_w_base + 4;

                    engine_a_base <=
                        engine_a_base + vector_count;

                    output_count <= 0;

                    state <= START_TILE;

                end


                DONE: begin

                    done <= 1;

                    state <= IDLE;

                end


                default:
                    state <= IDLE;

            endcase
        end
    end

endmodule
