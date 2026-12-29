`timescale 1ns / 1ps

module npu_top #(
    parameter ADDR_WIDTH = 12
)(
    input wire clk,
    input wire rst,

    // Configuration
    input wire start,

    input wire [ADDR_WIDTH-1:0] weight_base,
    input wire [ADDR_WIDTH-1:0] act_base,

    input wire [15:0] num_k_tiles,
    input wire [2:0] num_vectors,

    output wire busy,
    output wire done,
    output wire error,

    // SRAM read interface
    output wire rd_en,
    output wire [ADDR_WIDTH-1:0] rd_addr,

    input wire [31:0] rd_data,
    input wire rd_valid,

    // Final INT32 result interface
    input wire [1:0] result_addr,

    output wire [127:0] result_out
);

    // Controller to SRAM engine

    wire engine_start;
    wire engine_busy;
    wire engine_done;

    wire [ADDR_WIDTH-1:0] engine_w_base;
    wire [ADDR_WIDTH-1:0] engine_a_base;

    wire [15:0] engine_num_vectors;


    // SRAM engine to datapath

    wire [127:0] weights;
    wire weight_load;

    wire [31:0] activations;
    wire activation_valid;


    // Datapath to accumulator

    wire [127:0] partial_results;
    wire result_valid;


    // Controller to accumulator

    wire accum_wr_valid;
    wire first_tile;

    wire [1:0] accum_wr_addr;


    // Reference controller

    npu_tile_controller #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) CTRL (
        .clk(clk),
        .rst(rst),

        .start(start),

        .weight_base(weight_base),
        .act_base(act_base),

        .num_k_tiles(num_k_tiles),
        .num_vectors(num_vectors),

        .busy(busy),
        .done(done),
        .error(error),

        .engine_start(engine_start),
        .engine_busy(engine_busy),

        .engine_w_base(engine_w_base),
        .engine_a_base(engine_a_base),

        .engine_num_vectors(
            engine_num_vectors
        ),

        .result_valid(result_valid),

        .accum_wr_valid(accum_wr_valid),
        .first_tile(first_tile),

        .accum_wr_addr(accum_wr_addr)
    );


    // SRAM engine

    sram_engine #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) ENGINE (
        .clk(clk),
        .rst(rst),

        .start(engine_start),

        .weight_base(engine_w_base),
        .act_base(engine_a_base),

        .num_vectors(engine_num_vectors),

        .busy(engine_busy),
        .done(engine_done),

        .rd_en(rd_en),
        .rd_addr(rd_addr),

        .rd_data(rd_data),
        .rd_valid(rd_valid),

        .weights(weights),
        .weight_load(weight_load),

        .activations(activations),
        .activation_valid(activation_valid)
    );


    // Computational datapath

    npu_datapath #(
        .N(4)
    ) DATAPATH (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),
        .weights(weights),

        .activations(activations),
        .activation_valid(activation_valid),

        .results(partial_results),
        .result_valid(result_valid)
    );


    // Accumulation buffer

    accum_buffer #(
        .N(4),
        .DEPTH(4)
    ) ACCUM (
        .clk(clk),
        .rst(rst),

        .wr_valid(accum_wr_valid),
        .first_tile(first_tile),

        .wr_addr(accum_wr_addr),

        .partial_in(partial_results),

        .rd_addr(result_addr),
        .result_out(result_out)
    );

endmodule