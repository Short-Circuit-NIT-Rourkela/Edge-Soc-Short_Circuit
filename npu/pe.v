`timescale 1ns / 1ps

module pe (
    input wire clk,
    input wire rst,

    // Weight loading
    input wire weight_load,
    input wire signed [7:0] weight_in,

    // Activation input
    input wire signed [7:0] act_in,
    input wire act_valid_in,

    // Partial sum input
    input wire signed [31:0] psum_in,
    input wire psum_valid_in,

    // Activation output
    output reg signed [7:0] act_out,
    output reg act_valid_out,

    // Partial sum output
    output reg signed [31:0] psum_out,
    output reg psum_valid_out
);

    reg signed [7:0] weight_reg;

    wire signed [15:0] product;
    wire signed [31:0] product_ext;

    // Signed multiplication
    assign product = act_in * weight_reg;

    // Sign extension
    assign product_ext =
        {{16{product[15]}}, product};

    always @(posedge clk) begin

        if (rst) begin

            weight_reg <= 0;
            act_out <= 0;
            psum_out <= 0;

            act_valid_out <= 0;
            psum_valid_out <= 0;

        end

        else if (weight_load) begin

            weight_reg <= weight_in;

            act_valid_out <= 0;
            psum_valid_out <= 0;

        end

        else begin

            // Forward activation
            act_valid_out <= act_valid_in;

            if (act_valid_in)
                act_out <= act_in;

            // Calculate partial sum
            psum_valid_out <=
                act_valid_in && psum_valid_in;

            if (act_valid_in && psum_valid_in)
                psum_out <= psum_in + product_ext;

        end
    end

endmodule
