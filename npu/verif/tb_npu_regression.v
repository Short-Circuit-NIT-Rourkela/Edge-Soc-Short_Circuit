`timescale 1ns/1ps

module tb_npu_regression;

    reg clk = 0;
    reg rst;
    reg start;

    reg [11:0] weight_base;
    reg [11:0] act_base;

    reg [15:0] num_k_tiles;
    reg [2:0] num_vectors;

    wire busy;
    wire done;
    wire error;

    wire rd_en;
    wire [11:0] rd_addr;
    wire [31:0] rd_data;
    wire rd_valid;

    reg [1:0] result_addr;
    wire [127:0] result_out;

    // Maximum dimensions: M=4, K=32, P=4

    reg signed [7:0] A [0:3][0:31];
    reg signed [7:0] W [0:31][0:3];

    reg signed [31:0] C [0:3][0:3];

    integer total_tests = 0;
    integer passed_tests = 0;
    integer errors = 0;
    integer checked = 0;

    integer test_id;
    integer m_random;
    integer tiles_random;

    integer seed = 42;


    // NPU instantiation

    npu_top DUT (
        .clk(clk),
        .rst(rst),
        .start(start),

        .weight_base(weight_base),
        .act_base(act_base),

        .num_k_tiles(num_k_tiles),
        .num_vectors(num_vectors),

        .busy(busy),
        .done(done),
        .error(error),

        .rd_en(rd_en),
        .rd_addr(rd_addr),
        .rd_data(rd_data),
        .rd_valid(rd_valid),

        .result_addr(result_addr),
        .result_out(result_out)
    );


    // SRAM instantiation

    sram_model MEMORY (
        .clk(clk),
        .rst(rst),

        .rd_en(rd_en),
        .rd_addr(rd_addr),

        .rd_data(rd_data),
        .rd_valid(rd_valid)
    );


    // Clock generation

    always #5 clk = ~clk;


    // Random signed INT8 generator
    // Corrected for standard Verilog

    function signed [7:0] random_int8;

        input dummy;

        begin

            random_int8 = $random(seed);

        end

    endfunction


    // Main regression test task

    task run_test;

        input integer M;
        input integer TILES;
        input integer mode;

        integer K;
        integer r, c, k, t;
        integer local_errors;

        reg signed [31:0] actual;

        begin

            K = TILES * 4;

            local_errors = 0;

            total_tests = total_tests + 1;


            // Generate activation matrix

            for (r = 0; r < M; r = r + 1)
            begin

                for (k = 0; k < K; k = k + 1)
                begin

                    case (mode)

                        1: A[r][k] = 0;

                        3: A[r][k] = -128;

                        4: A[r][k] = 127;

                        default:
                            A[r][k] =
                                random_int8(1'b0);

                    endcase

                end
            end


            // Generate weight matrix

            for (k = 0; k < K; k = k + 1)
            begin

                for (c = 0; c < 4; c = c + 1)
                begin

                    case (mode)

                        2: W[k][c] = 0;

                        3: W[k][c] = -128;

                        4: W[k][c] = 127;

                        5: W[k][c] =
                            (k == c) ? 1 : 0;

                        default:
                            W[k][c] =
                                random_int8(1'b0);

                    endcase

                end
            end


            // Independent golden matrix multiplication

            for (r = 0; r < M; r = r + 1)
            begin

                for (c = 0; c < 4; c = c + 1)
                begin

                    C[r][c] = 0;

                    for (k = 0; k < K; k = k + 1)

                        C[r][c] = C[r][c] +
                                  A[r][k] * W[k][c];

                end
            end


            // Vary SRAM base addresses

            @(negedge clk);

            weight_base =
                100 + (total_tests % 20)*32;

            act_base =
                1000 + (total_tests % 20)*32;

            num_vectors = M;
            num_k_tiles = TILES;


            // Store weights in SRAM

            for (k = 0; k < K; k = k + 1)
            begin

                MEMORY.mem[weight_base + k] = {

                    W[k][3],
                    W[k][2],
                    W[k][1],
                    W[k][0]

                };

            end


            // Store activations in tile-major order

            for (t = 0; t < TILES; t = t + 1)
            begin

                for (r = 0; r < M; r = r + 1)
                begin

                    MEMORY.mem[act_base + t*M + r] = {

                        A[r][t*4 + 3],
                        A[r][t*4 + 2],
                        A[r][t*4 + 1],
                        A[r][t*4]

                    };

                end
            end


            // Start computation

            start = 1;

            @(negedge clk);

            start = 0;


            // Wait for NPU completion

            wait(done == 1);

            @(negedge clk);


            // Check configuration error

            if (error !== 1'b0)

                local_errors = local_errors + 1;


            // Verify every output element

            for (r = 0; r < M; r = r + 1)
            begin

                result_addr = r;

                #1;

                for (c = 0; c < 4; c = c + 1)
                begin

                    actual =
                        result_out[c*32 +: 32];

                    checked = checked + 1;

                    if (actual !== C[r][c])
                    begin

                        local_errors =
                            local_errors + 1;

                        $display(
                            "FAIL: Test=%0d Row=%0d Col=%0d",
                            total_tests, r, c
                        );

                        $display(
                            "Expected=%0d Actual=%0d",
                            C[r][c], actual
                        );

                    end
                end
            end


            // Individual test summary

            if (local_errors == 0)
            begin

                passed_tests = passed_tests + 1;

                $display(
                    "PASS: Test=%0d M=%0d K=%0d Mode=%0d",
                    total_tests, M, K, mode
                );

            end

            else

                errors = errors + local_errors;


            @(negedge clk);

        end

    endtask


    // Invalid configuration test

    task invalid_test;

        input [2:0] M;
        input [15:0] TILES;

        begin

            total_tests = total_tests + 1;

            @(negedge clk);

            num_vectors = M;
            num_k_tiles = TILES;

            start = 1;

            @(negedge clk);

            start = 0;

            wait(done == 1);

            #1;

            if (error === 1'b1 &&
                busy === 1'b0)
            begin

                passed_tests = passed_tests + 1;

                $display(
                    "PASS: Invalid configuration M=%0d Tiles=%0d",
                    M, TILES
                );

            end

            else begin

                errors = errors + 1;

                $display(
                    "FAIL: Invalid configuration"
                );

            end

            @(negedge clk);

        end

    endtask


    // Main test sequence

    initial begin

        rst = 1;
        start = 0;

        weight_base = 0;
        act_base = 0;

        num_vectors = 0;
        num_k_tiles = 0;

        result_addr = 0;


        // Initial reset

        repeat (3)
            @(negedge clk);

        rst = 0;


        $display("--------------------------------");
        $display("STARTING NPU REGRESSION");
        $display("--------------------------------");


        // Test 1: Single K tile

        run_test(4, 1, 0);


        // Test 2: Two K tiles

        run_test(4, 2, 0);


        // Test 3: Eight K tiles

        run_test(4, 8, 0);


        // Test 4: Zero activations

        run_test(4, 4, 1);


        // Test 5: Zero weights

        run_test(4, 4, 2);


        // Test 6: -128 multiplied by -128

        run_test(4, 8, 3);


        // Test 7: 127 multiplied by 127

        run_test(4, 8, 4);


        // Test 8: Identity matrix

        run_test(4, 1, 5);


        // Tests 9-11:
        // Different activation counts

        run_test(1, 2, 0);
        run_test(2, 2, 0);
        run_test(3, 2, 0);


        // Tests 12-111:
        // 100 randomized computations

        for (test_id = 0;
             test_id < 100;
             test_id = test_id + 1)
        begin

            m_random = 1 + (($random(seed) & 32'h7FFFFFFF) % 4);

            tiles_random = 1 + (($random(seed) & 32'h7FFFFFFF) % 8);

            run_test(
                m_random,
                tiles_random,
                0
            );

        end


        // Tests 112-114:
        // Invalid configurations

        invalid_test(0, 2);
        invalid_test(5, 2);
        invalid_test(4, 0);


        // Test 115:
        // Recovery after invalid commands

        run_test(4, 3, 0);


        // Final regression summary

        $display("--------------------------------");

        $display("NPU REGRESSION SUMMARY");

        $display("Total tests    = %0d", total_tests);

        $display("Passed tests   = %0d", passed_tests);

        $display("Failed tests   = %0d",
                 total_tests - passed_tests);

        $display("Values checked = %0d", checked);

        $display("Errors         = %0d", errors);

        $display("--------------------------------");


        if (errors == 0 &&
            passed_tests == total_tests)

            $display(
                "ALL NPU REGRESSION TESTS PASSED"
            );

        else

            $display("NPU REGRESSION FAILED");

        $finish;

    end


    // Global timeout protection

    initial begin

        #10000000;

        $display("Regression timeout");
        
        $finish;
    end

endmodule