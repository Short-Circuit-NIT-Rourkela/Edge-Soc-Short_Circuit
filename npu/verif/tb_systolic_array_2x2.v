`timescale 1ns / 1ps

`timescale 1ns/1ps

module tb_systolic_array_2x2;

    reg clk = 0;
    reg rst;

    reg weight_load;

    reg signed [7:0] w00, w01;
    reg signed [7:0] w10, w11;

    reg signed [7:0] a0, a1;

    reg a0_valid, a1_valid;

    wire signed [31:0] c0, c1;

    wire c0_valid, c1_valid;

    integer errors = 0;
    integer cycle = 0;

    systolic_array_2x2 dut (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),

        .w00(w00),
        .w01(w01),
        .w10(w10),
        .w11(w11),

        .a0(a0),
        .a1(a1),

        .a0_valid(a0_valid),
        .a1_valid(a1_valid),

        .c0(c0),
        .c1(c1),

        .c0_valid(c0_valid),
        .c1_valid(c1_valid)
    );

    always #5 clk = ~clk;


    // Apply inputs and verify outputs
    task check_cycle;

        input signed [7:0] in0;
        input signed [7:0] in1;

        input v0;
        input v1;

        input signed [31:0] expected0;
        input signed [31:0] expected1;

        input ev0;
        input ev1;

        begin

            @(negedge clk);

            weight_load = 0;

            a0 = in0;
            a1 = in1;

            a0_valid = v0;
            a1_valid = v1;

            @(posedge clk);
            #1;

            cycle = cycle + 1;

            if (
                (c0_valid !== ev0) ||
                (c1_valid !== ev1) ||
                (ev0 && (c0 !== expected0)) ||
                (ev1 && (c1 !== expected1))
            ) begin

                $display("FAIL: Cycle %0d", cycle);

                $display("C0=%0d Expected=%0d",
                         c0, expected0);

                $display("C1=%0d Expected=%0d",
                         c1, expected1);

                errors = errors + 1;

            end

            else begin

                $display("PASS: Cycle %0d", cycle);

                if (c0_valid)
                    $display("Column 0 = %0d", c0);

                if (c1_valid)
                    $display("Column 1 = %0d", c1);

            end
        end
    endtask


    initial begin

        rst = 1;
        weight_load = 0;

        w00 = 0;
        w01 = 0;
        w10 = 0;
        w11 = 0;

        a0 = 0;
        a1 = 0;

        a0_valid = 0;
        a1_valid = 0;

        // Reset
        @(posedge clk);
        #1;

        if (c0_valid !== 1'b0 ||
            c1_valid !== 1'b0)
            errors = errors + 1;

        // Load weight matrix
        @(negedge clk);

        rst = 0;

        w00 = 5;
        w01 = 6;
        w10 = 7;
        w11 = 8;

        weight_load = 1;

        @(posedge clk);
        #1;

        // Cycle 1
        check_cycle(1, 0, 1, 0,
                    0, 0, 0, 0);

        // Cycle 2
        check_cycle(3, 2, 1, 1,
                    19, 0, 1, 0);

        // Cycle 3
        check_cycle(0, 4, 0, 1,
                    43, 22, 1, 1);

        // Cycle 4
        check_cycle(0, 0, 0, 0,
                    0, 50, 0, 1);

        // Cycle 5: Pipeline empty
        check_cycle(0, 0, 0, 0,
                    0, 0, 0, 0);

        if (errors == 0)
            $display("ALL ARRAY TESTS PASSED");
        else
            $display("FAILED: %0d errors", errors);

        $finish;

    end

endmodule
