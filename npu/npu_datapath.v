`timescale 1ns / 1ps

module npu_datapath #(
    parameter N = 4
)(
    input wire clk,
    input wire rst,

    input wire weight_load,

    input wire [N*N*8-1:0] weights,

    input wire [N*8-1:0] activations,
    input wire activation_valid,

    output wire [N*32-1:0] results,
    output wire result_valid
);

    // Input skew connections

    wire [N*8-1:0] skewed_data;

    wire [N-1:0] skewed_valid;

    // Raw systolic array outputs

    wire [N*32-1:0] raw_results;

    wire [N-1:0] raw_valid;


    input_skew #(
        .N(N)
    ) SKEW (
        .clk(clk),
        .rst(rst),
        .clear(weight_load),

        .data_in(activations),
        .valid_in(activation_valid),

        .data_out(skewed_data),
        .valid_out(skewed_valid)
    );


    systolic_array #(
        .N(N)
    ) ARRAY (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),
        .weights(weights),

        .activations(skewed_data),
        .activation_valid(skewed_valid),

        .results(raw_results),
        .result_valid(raw_valid)
    );


    output_align #(
        .N(N)
    ) ALIGN (
        .clk(clk),
        .rst(rst),
        .clear(weight_load),

        .data_in(raw_results),
        .valid_in(raw_valid),

        .data_out(results),
        .valid_out(result_valid)
    );

endmodule
