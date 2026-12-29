`timescale 1ns/1ps

module tb_npu_datapath;

    parameter N = 4;

    reg clk = 0;
    reg rst;

    reg weight_load;

    reg [N*N*8-1:0] weights;

    reg [N*8-1:0] activations;

    reg activation_valid;

    wire [N*32-1:0] results;

    wire result_valid;

    reg signed [7:0] A [0:N-1][0:N-1];

    reg signed [7:0] W [0:N-1][0:N-1];

    reg signed [31:0] C [0:N-1][0:N-1];

    reg signed [31:0] actual;

    integer r, c, k, t;
    integer idx;
    integer errors = 0;
    integer checked = 0;

    npu_datapath #(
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


        // Activation matrix

        for (r = 0; r < N; r = r + 1)
            for (c = 0; c < N; c = c + 1)
                A[r][c] = r*N+c+1;


        // Weight matrix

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


        // Golden matrix multiplication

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


        // Supply complete activation vectors

        for (t = 1; t <= 3*N-1; t = t + 1)
        begin

            @(negedge clk);

            weight_load = 0;
            activations = 0;
            activation_valid = 0;

            if (t <= N)
            begin

                activation_valid = 1;

                for (c = 0; c < N; c = c + 1)

                    activations[c*8 +: 8] =
                        A[t-1][c];

            end


            @(posedge clk);
            #1;


            // First complete vector appears
            // at cycle 2*N-1

            idx = t - (2*N-1);

            if (idx >= 0 && idx < N)
            begin

                if (result_valid !== 1'b1)
                begin
                    errors = errors + 1;
                    $display("FAIL: Missing valid");
                end

                else begin

                    $write("Cycle %0d Row %0d: ",
                           t, idx);

                    for (c = 0; c < N; c = c + 1)
                    begin

                        actual =
                            results[c*32 +: 32];

                        $write("%0d ", actual);

                        if (actual !== C[idx][c])
                            errors = errors + 1;

                        checked = checked + 1;

                    end

                    $display("");

                end
            end

            else if (result_valid !== 1'b0)
            begin

                errors = errors + 1;

                $display("FAIL: Unexpected valid");

            end

        end


        if (errors == 0 && checked == N*N)
            $display("NPU DATAPATH TEST PASSED");

        else
            $display("FAILED: %0d errors", errors);
        $finish;

    end

endmodule