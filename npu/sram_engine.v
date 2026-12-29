`timescale 1ns / 1ps

module sram_engine #(
    parameter ADDR_WIDTH = 12
)(
    input wire clk,
    input wire rst,

    // Controller interface
    input wire start,

    input wire [ADDR_WIDTH-1:0] weight_base,
    input wire [ADDR_WIDTH-1:0] act_base,

    input wire [15:0] num_vectors,

    output wire busy,
    output reg done,

    // SRAM interface
    output reg rd_en,
    output reg [ADDR_WIDTH-1:0] rd_addr,

    input wire [31:0] rd_data,
    input wire rd_valid,

    // Datapath interface
    output reg [127:0] weights,
    output wire weight_load,

    output wire [31:0] activations,
    output wire activation_valid
);

    localparam IDLE         = 3'd0;
    localparam WEIGHT_REQ   = 3'd1;
    localparam WEIGHT_WAIT  = 3'd2;
    localparam LOAD_WEIGHTS = 3'd3;
    localparam ACT_REQ      = 3'd4;
    localparam ACT_WAIT     = 3'd5;

    reg [2:0] state;

    reg [1:0] weight_count;
    reg [15:0] act_count;

    // Store controller parameters
    reg [ADDR_WIDTH-1:0] w_base;
    reg [ADDR_WIDTH-1:0] a_base;

    reg [15:0] total_vectors;


    assign busy = (state != IDLE);

    assign weight_load =
        (state == LOAD_WEIGHTS) && !rst;

    assign activations = rd_data;

    assign activation_valid =
        (state == ACT_WAIT) && rd_valid && !rst;


    // Memory request generation

    always @(*) begin

        rd_en = 0;
        rd_addr = 0;

        case (state)

            WEIGHT_REQ: begin

                rd_en = 1;

                rd_addr =
                    w_base + weight_count;

            end

            ACT_REQ: begin

                rd_en = 1;

                rd_addr =
                    a_base + act_count;

            end

            default: begin

                rd_en = 0;
                rd_addr = 0;

            end

        endcase

        if (rst)
            rd_en = 0;

    end


    // Main FSM

    always @(posedge clk) begin

        if (rst) begin

            state <= IDLE;

            weight_count <= 0;
            act_count <= 0;

            weights <= 0;

            w_base <= 0;
            a_base <= 0;

            total_vectors <= 0;

            done <= 0;

        end

        else begin

            done <= 0;

            case (state)

                IDLE: begin

                    if (start) begin

                        w_base <= weight_base;
                        a_base <= act_base;

                        total_vectors <= num_vectors;

                        weight_count <= 0;
                        act_count <= 0;

                        if (num_vectors == 0)
                            done <= 1;

                        else
                            state <= WEIGHT_REQ;

                    end

                end


                WEIGHT_REQ: begin

                    state <= WEIGHT_WAIT;

                end


                WEIGHT_WAIT: begin

                    if (rd_valid) begin

                        weights[
                            weight_count*32 +: 32
                        ] <= rd_data;

                        if (weight_count == 3)

                            state <= LOAD_WEIGHTS;

                        else begin

                            weight_count <=
                                weight_count + 1;

                            state <= WEIGHT_REQ;

                        end
                    end

                end


                LOAD_WEIGHTS: begin

                    state <= ACT_REQ;

                end


                ACT_REQ: begin

                    state <= ACT_WAIT;

                end


                ACT_WAIT: begin

                    if (rd_valid) begin

                        if (act_count ==
                            total_vectors - 1)
                        begin

                            done <= 1;

                            state <= IDLE;

                        end

                        else begin

                            act_count <=
                                act_count + 1;

                            state <= ACT_REQ;

                        end
                    end

                end


                default:
                    state <= IDLE;

            endcase

        end
    end

endmodule