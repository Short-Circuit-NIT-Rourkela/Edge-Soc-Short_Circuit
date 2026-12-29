`timescale 1ns / 1ps

module systolic_array_2x2 (

    input wire clk,
    input wire rst,

    input wire weight_load,

    // Weights
    input wire signed [7:0] w00,
    input wire signed [7:0] w01,
    input wire signed [7:0] w10,
    input wire signed [7:0] w11,

    // Activation inputs
    input wire signed [7:0] a0,
    input wire signed [7:0] a1,

    input wire a0_valid,
    input wire a1_valid,

    // Column outputs
    output wire signed [31:0] c0,
    output wire signed [31:0] c1,

    output wire c0_valid,
    output wire c1_valid
);

    // Horizontal activation connections
    wire signed [7:0] act_00_01;
    wire signed [7:0] act_10_11;

    wire av_00_01;
    wire av_10_11;

    // Vertical partial sum connections
    wire signed [31:0] psum_00_10;
    wire signed [31:0] psum_01_11;

    wire pv_00_10;
    wire pv_01_11;


    // PE00: Top-left
    pe PE00 (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),
        .weight_in(w00),

        .act_in(a0),
        .act_valid_in(a0_valid),

        .psum_in(32'sd0),
        .psum_valid_in(a0_valid),

        .act_out(act_00_01),
        .act_valid_out(av_00_01),

        .psum_out(psum_00_10),
        .psum_valid_out(pv_00_10)
    );


    // PE01: Top-right
    pe PE01 (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),
        .weight_in(w01),

        .act_in(act_00_01),
        .act_valid_in(av_00_01),

        .psum_in(32'sd0),
        .psum_valid_in(av_00_01),

        .act_out(),
        .act_valid_out(),

        .psum_out(psum_01_11),
        .psum_valid_out(pv_01_11)
    );


    // PE10: Bottom-left
    pe PE10 (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),
        .weight_in(w10),

        .act_in(a1),
        .act_valid_in(a1_valid),

        .psum_in(psum_00_10),
        .psum_valid_in(pv_00_10),

        .act_out(act_10_11),
        .act_valid_out(av_10_11),

        .psum_out(c0),
        .psum_valid_out(c0_valid)
    );


    // PE11: Bottom-right
    pe PE11 (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),
        .weight_in(w11),

        .act_in(act_10_11),
        .act_valid_in(av_10_11),

        .psum_in(psum_01_11),
        .psum_valid_in(pv_01_11),

        .act_out(),
        .act_valid_out(),

        .psum_out(c1),
        .psum_valid_out(c1_valid)
    );

endmodule