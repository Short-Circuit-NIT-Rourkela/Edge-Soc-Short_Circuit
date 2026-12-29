`timescale 1ns / 1ps

module tb_mac;

    reg clk;
    reg rst;
    reg clear;
    reg en;

    reg signed [7:0] a;
    reg signed [7:0] b;

    wire signed [31:0] acc;

    integer errors;

    // Instantiate DUT
    mac dut (
        .clk(clk),
        .rst(rst),
        .clear(clear),
        .en(en),
        .a(a),
        .b(b),
        .acc(acc)
    );

    // Clock: 10 ns period
    initial clk = 0;
    always #5 clk = ~clk;

    // Task to apply inputs and check output
    task check;
        input signed [7:0] in_a;
        input signed [7:0] in_b;
        input enable;
        input clr;
        input signed [31:0] expected;

        begin
            @(negedge clk);

            a = in_a;
            b = in_b;
            en = enable;
            clear = clr;

            @(posedge clk);
            #1;

            if (acc !== expected) begin
                $display("FAIL: A=%0d B=%0d ACC=%0d Expected=%0d",
                         a, b, acc, expected);

                errors = errors + 1;
            end

            else begin
                $display("PASS: A=%0d B=%0d ACC=%0d",
                         a, b, acc);
            end
        end
    endtask

    initial begin

        rst = 1;
        clear = 0;
        en = 0;
        a = 0;
        b = 0;
        errors = 0;

        // Check reset
        @(posedge clk);
        #1;

        if (acc !== 32'sd0)
            errors = errors + 1;

        @(negedge clk);
        rst = 0;

        // Test 1: Positive multiplication
        check(2, 3, 1, 0, 6);

        // Test 2: Negative product
        check(3, -2, 1, 0, 0);

        // Test 3: Negative accumulation
        check(-4, 1, 1, 0, -4);

        // Test 4: Enable disabled
        check(7, 8, 0, 0, -4);

        // Test 5: Continue accumulation
        check(5, 4, 1, 0, 16);

        // Test 6: Clear priority over enable
        check(10, 10, 1, 1, 0);

        // Test 7: Maximum positive product
        check(-128, -128, 1, 0, 16384);

        // Test 8: Exceed signed 16-bit range
        check(-128, -128, 1, 0, 32768);

        // Test 9: Extreme negative product
        check(-128, 127, 1, 0, 16512);

        // Test 10: Multiplication by zero
        check(0, 100, 1, 0, 16512);

        // Test 11: Clear accumulator
        check(0, 0, 0, 1, 0);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TEST FAILED: %0d errors", errors);

        $finish;
    end

endmodule

