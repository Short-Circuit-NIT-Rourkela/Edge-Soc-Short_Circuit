`timescale 1ns / 1ps

module mac (
    input wire clk,
    input wire rst,
    input wire clear,
    input wire en,

    input wire signed [7:0] a,
    input wire signed [7:0] b,

    output reg signed [31:0] acc
);

    wire signed [15:0] product;
    wire signed [31:0] product_ext;

    // Signed multiplication
    assign product = a * b;

    // Sign extension from 16 to 32 bits
    assign product_ext = {{16{product[15]}}, product};

    // Accumulator register
    always @(posedge clk) begin
        if (rst)
            acc <= 32'sd0;

        else if (clear)
            acc <= 32'sd0;

        else if (en)
            acc <= acc + product_ext;
    end

endmodule
