`timescale 1ns / 1ps

module sram_model #(
    parameter ADDR_WIDTH = 12
)(
    input wire clk,
    input wire rst,

    input wire rd_en,

    input wire [ADDR_WIDTH-1:0] rd_addr,

    output reg [31:0] rd_data,
    output reg rd_valid
);

    reg [31:0] mem [
        0:(1 << ADDR_WIDTH)-1
    ];

    always @(posedge clk) begin

        if (rst) begin

            rd_data <= 0;
            rd_valid <= 0;

        end

        else begin

            rd_valid <= rd_en;

            if (rd_en)
                rd_data <= mem[rd_addr];

        end

    end

endmodule