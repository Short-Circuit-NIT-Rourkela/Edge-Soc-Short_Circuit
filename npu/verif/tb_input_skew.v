`timescale 1ns/1ps

module tb_input_skew;

    reg clk = 0;
    reg rst;
    reg clear;

    reg [31:0] data_in;
    reg valid_in;

    wire [31:0] data_out;
    wire [3:0] valid_out;

    integer errors = 0;

    input_skew #(
        .N(4)
    ) dut (
        .clk(clk),
        .rst(rst),
        .clear(clear),
        .data_in(data_in),
        .valid_in(valid_in),
        .data_out(data_out),
        .valid_out(valid_out)
    );

    always #5 clk = ~clk;

    task check;

        input [31:0] in_data;
        input in_valid;

        input [31:0] expected;
        input [3:0] expected_valid;

        integer r;

        begin

            @(negedge clk);

            data_in = in_data;
            valid_in = in_valid;

            #1;

            if (valid_out !== expected_valid)
                errors = errors + 1;

            for (r = 0; r < 4; r = r + 1)
            begin

                if (expected_valid[r] &&
                    data_out[r*8 +: 8] !==
                    expected[r*8 +: 8])
                begin
                    errors = errors + 1;
                end

            end

            $display(
                "Rows = %0d %0d %0d %0d Valid = %b",
                data_out[7:0],
                data_out[15:8],
                data_out[23:16],
                data_out[31:24],
                valid_out
            );

            @(posedge clk);
            #1;

        end
    endtask

    initial begin

        rst = 1;
        clear = 0;
        data_in = 0;
        valid_in = 0;

        @(posedge clk);
        #1;

        @(negedge clk);
        rst = 0;

        // Cycle 1
        check(
            {8'd4,8'd3,8'd2,8'd1}, 1,
            {8'd0,8'd0,8'd0,8'd1}, 4'b0001
        );

        // Cycle 2
        check(
            {8'd8,8'd7,8'd6,8'd5}, 1,
            {8'd0,8'd0,8'd2,8'd5}, 4'b0011
        );

        // Cycle 3
        check(
            {8'd12,8'd11,8'd10,8'd9}, 1,
            {8'd0,8'd3,8'd6,8'd9}, 4'b0111
        );

        // Cycle 4
        check(
            {8'd16,8'd15,8'd14,8'd13}, 1,
            {8'd4,8'd7,8'd10,8'd13}, 4'b1111
        );

        // Cycle 5
        check(
            0, 0,
            {8'd8,8'd11,8'd14,8'd0}, 4'b1110
        );

        // Cycle 6
        check(
            0, 0,
            {8'd12,8'd15,8'd0,8'd0}, 4'b1100
        );

        // Cycle 7
        check(
            0, 0,
            {8'd16,8'd0,8'd0,8'd0}, 4'b1000
        );

        // Cycle 8
        check(0, 0, 0, 4'b0000);

        if (errors == 0)
            $display("INPUT SKEW TEST PASSED");
        else
            $display("FAILED: %0d errors", errors);
                $finish;

    end

endmodule