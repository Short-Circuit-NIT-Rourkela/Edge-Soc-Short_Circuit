
`timescale 1ns / 1ps

module tb_mac_exhaustive;

    reg clk;
    reg rst;
    reg clear;
    reg en;

    reg signed [7:0] a;
    reg signed [7:0] b;

    wire signed [31:0] acc;

    integer i, j;
    integer expected;
    integer errors;
    integer tests;
    integer zero_errors;

    // Instantiate MAC
    mac DUT (
        .clk(clk),
        .rst(rst),
        .clear(clear),
        .en(en),
        .a(a),
        .b(b),
        .acc(acc)
    );

    // 10 ns clock
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin

        rst = 1;
        clear = 0;
        en = 0;
        a = 0;
        b = 0;

        errors = 0;
        tests = 0;
        zero_errors = 0;

        $display("----------------------------------");
        $display("STARTING EXHAUSTIVE INT8 MAC TEST");
        $display("----------------------------------");

        // Apply reset
        repeat(2) @(posedge clk);

        @(negedge clk);
        rst = 0;

        // Test every possible signed INT8 pair
        for (i = -128; i <= 127; i = i + 1) begin

            for (j = -128; j <= 127; j = j + 1) begin

                // Step 1: Clear accumulator
                @(negedge clk);
                clear = 1;
                en = 0;
                a = i;
                b = j;

                @(posedge clk);
                #1;

                if (acc !== 32'sd0) begin
                    errors = errors + 1;
                    zero_errors = zero_errors + 1;

                    if (zero_errors <= 5)
                        $display("CLEAR FAIL: A=%0d B=%0d",
                                 i, j);
                end

                // Step 2: Apply multiplication
                @(negedge clk);
                clear = 0;
                en = 1;

                // Independent reference calculation
                expected = i * j;

                @(posedge clk);
                #1;

                tests = tests + 1;

                // Step 3: Compare actual and expected
                if (acc !== expected) begin

                    errors = errors + 1;

                    if (errors <= 10)
                        $display(
                            "FAIL: A=%0d B=%0d ACC=%0d EXPECTED=%0d",
                            i, j, acc, expected
                        );

                end

            end
        end

        // Disable MAC
        @(negedge clk);
        en = 0;

        $display("----------------------------------");
        $display("EXHAUSTIVE MAC TEST SUMMARY");
        $display("----------------------------------");

        $display("Total multiplication tests = %0d", tests);
        $display("Expected tests              = 65536");
        $display("Clear errors                = %0d", zero_errors);
        $display("Total errors                = %0d", errors);

        if (errors == 0 && tests == 65536) begin
            $display("----------------------------------");
            $display("ALL 65536 MAC PAIRS PASSED!");
            $display("----------------------------------");
        end
        else begin
            $display("----------------------------------");
            $display("EXHAUSTIVE MAC TEST FAILED");
            $display("----------------------------------");
        end

        $finish;

    end

    // Simulation timeout protection
    initial begin
        #2000000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule
