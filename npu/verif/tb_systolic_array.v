`timescale 1ns/1ps

module tb_systolic_array;

    parameter N = 4;

    reg clk = 0;
    reg rst;

    reg weight_load;

    reg [N*N*8-1:0] weights;

    reg [N*8-1:0] activations;

    reg [N-1:0] activation_valid;

    wire [N*32-1:0] results;

    wire [N-1:0] result_valid;

    // Input matrices
    reg signed [7:0]
        A [0:N-1][0:N-1];

    reg signed [7:0]
        W [0:N-1][0:N-1];

    // Expected output matrix
    reg signed [31:0]
        C [0:N-1][0:N-1];

    reg signed [31:0] actual;

    integer r, c, k, t;
    integer idx;
    integer errors = 0;
    integer checked = 0;

    systolic_array #(
        .N(N)
    ) dut (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),

        .weights(weights),

        .activations(activations),

        .activation_valid(activation_valid),

        .results(results),

        .result_valid(result_valid)
    );

    always #5 clk = ~clk;

    initial begin

        rst = 1;
        weight_load = 0;

        weights = 0;
        activations = 0;
        activation_valid = 0;

        // Initialize activation matrix
        for (r = 0; r < N; r = r + 1)
            for (c = 0; c < N; c = c + 1)
                A[r][c] = r*N + c + 1;

        // Initialize weight matrix
        // This example assumes N = 4

        W[0][0] = 1;
        W[0][1] = 2;
        W[0][2] = 0;
        W[0][3] = 1;

        W[1][0] = 0;
        W[1][1] = 1;
        W[1][2] = 2;
        W[1][3] = 1;

        W[2][0] = 1;
        W[2][1] = 0;
        W[2][2] = 1;
        W[2][3] = 2;

        W[3][0] = 2;
        W[3][1] = 1;
        W[3][2] = 0;
        W[3][3] = 1;

        // Calculate expected matrix multiplication
        for (r = 0; r < N; r = r + 1)
        begin

            for (c = 0; c < N; c = c + 1)
            begin

                C[r][c] = 0;

                for (k = 0; k < N; k = k + 1)

                    C[r][c] = C[r][c] +
                              A[r][k] * W[k][c];

            end
        end

        // Reset
        @(posedge clk);
        #1;

        if (result_valid !== {N{1'b0}})
            errors = errors + 1;

        // Load weights
        @(negedge clk);

        rst = 0;
        weight_load = 1;

        for (r = 0; r < N; r = r + 1)

            for (c = 0; c < N; c = c + 1)

                weights[(r*N+c)*8 +: 8] =
                    W[r][c];

        @(posedge clk);
        #1;

        // Run computation
        // One additional cycle checks pipeline drain

        for (t = 1; t <= 3*N-1; t = t + 1)
        begin

            @(negedge clk);

            weight_load = 0;

            activations = 0;
            activation_valid = 0;

            // Generate skewed activation inputs

            for (r = 0; r < N; r = r + 1)
            begin

                idx = t - 1 - r;

                if (idx >= 0 && idx < N)
                begin

                    activations[r*8 +: 8] =
                        A[idx][r];

                    activation_valid[r] = 1;

                end
            end

            @(posedge clk);
            #1;

            // Verify all column outputs

            for (c = 0; c < N; c = c + 1)
            begin

                idx = t - N - c;

                if (idx >= 0 && idx < N)
                begin

                    actual =
                        results[c*32 +: 32];

                    checked = checked + 1;

                    if (
                        result_valid[c] !== 1'b1 ||
                        actual !== C[idx][c]
                    )
                    begin

                        $display(
                            "FAIL: Cycle=%0d C[%0d][%0d]",
                            t, idx, c
                        );

                        $display(
                            "Expected=%0d Actual=%0d",
                            C[idx][c], actual
                        );

                        errors = errors + 1;

                    end

                    else begin

                        $display(
                            "PASS: Cycle=%0d C[%0d][%0d]=%0d",
                            t, idx, c, actual
                        );

                    end
                end

                else if (result_valid[c] !== 1'b0)
                begin

                    $display(
                        "FAIL: Unexpected valid at cycle %0d col %0d",
                        t, c
                    );

                    errors = errors + 1;

                end

            end
        end

        if (errors == 0 && checked == N*N)
        begin

            $display("ALL ARRAY TESTS PASSED");
            $display("Results checked = %0d", checked);

        end

        else begin

            $display("FAILED: %0d errors", errors);
            $finish;

        end

        $finish;

    end

endmodule