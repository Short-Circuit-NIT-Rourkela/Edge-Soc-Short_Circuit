`timescale 1ns/1ps

module tb_npu_boundary;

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

    reg [31:0] rd_data;
    reg rd_valid;

    reg [1:0] result_addr;
    wire [127:0] result_out;

    reg [31:0] mem [0:4095];

    integer errors = 0;
    integer tests = 0;
    integer passed = 0;

    integer delay_cycles = 0;
    integer remaining_delay;

    reg pending;
    reg [11:0] saved_addr;

    integer r, c;

    reg signed [31:0] actual;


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


    always #5 clk = ~clk;


    // SRAM model with configurable latency

    always @(posedge clk) begin

        if (rst) begin

            rd_data <= 0;
            rd_valid <= 0;

            pending <= 0;
            saved_addr <= 0;

            remaining_delay <= 0;

        end

        else begin

            rd_valid <= 0;

            if (pending) begin

                if (remaining_delay == 0)
                begin

                    rd_data <= mem[saved_addr];

                    rd_valid <= 1;

                    pending <= 0;

                end

                else

                    remaining_delay <=
                        remaining_delay - 1;

            end

            else if (rd_en) begin

                if (delay_cycles == 0)
                begin

                    rd_data <= mem[rd_addr];

                    rd_valid <= 1;

                end

                else begin

                    saved_addr <= rd_addr;

                    remaining_delay <=
                        delay_cycles - 1;

                    pending <= 1;

                end
            end

        end
    end


    // Load identity matrix and activations

    task load_memory;

        input integer wb;
        input integer ab;

        begin

            // Identity weight matrix

            mem[wb + 0] = 32'h00000001;
            mem[wb + 1] = 32'h00000100;
            mem[wb + 2] = 32'h00010000;
            mem[wb + 3] = 32'h01000000;

            // Activation matrix

            mem[ab + 0] = 32'h04030201;
            mem[ab + 1] = 32'h08070605;
            mem[ab + 2] = 32'h0C0B0A09;
            mem[ab + 3] = 32'h100F0E0D;

        end

    endtask


    // Start a valid NPU command

    task start_command;

        input integer wb;
        input integer ab;

        begin

            @(negedge clk);

            weight_base = wb;
            act_base = ab;

            num_vectors = 4;
            num_k_tiles = 1;

            start = 1;

            @(negedge clk);

            start = 0;

        end

    endtask


    // Verify identity matrix multiplication

    task check_identity;

        input integer test_number;

        integer row;
        integer col;
        integer expected;
        integer local_errors;

        begin

            local_errors = 0;

            wait(done == 1);

            @(negedge clk);

            if (error !== 1'b0)
                local_errors = local_errors + 1;

            if (busy !== 1'b0)
                local_errors = local_errors + 1;


            for (row = 0; row < 4; row = row + 1)
            begin

                result_addr = row;

                #1;

                for (col = 0; col < 4; col = col + 1)
                begin

                    actual =
                        result_out[col*32 +: 32];

                    expected = row*4 + col + 1;

                    if (actual !== expected)
                    begin

                        local_errors =
                            local_errors + 1;

                        $display(
                            "FAIL: Row=%0d Col=%0d",
                            row, col
                        );

                        $display(
                            "Expected=%0d Actual=%0d",
                            expected, actual
                        );

                    end
                end
            end


            tests = tests + 1;

            if (local_errors == 0)
            begin

                passed = passed + 1;

                $display(
                    "PASS: Boundary test %0d",
                    test_number
                );

            end

            else begin

                errors = errors + local_errors;

                $display(
                    "FAIL: Boundary test %0d",
                    test_number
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

        num_k_tiles = 0;
        num_vectors = 0;

        result_addr = 0;

        delay_cycles = 0;


        repeat (3)
            @(negedge clk);

        rst = 0;


        $display("--------------------------------");
        $display("STARTING NPU BOUNDARY TESTS");
        $display("--------------------------------");


        // TEST 1:
        // Normal SRAM operation

        load_memory(0, 100);

        delay_cycles = 0;

        start_command(0, 100);

        check_identity(1);


        // TEST 2:
        // SRAM response delayed by 2 cycles

        delay_cycles = 2;

        start_command(0, 100);

        check_identity(2);


        // TEST 3:
        // SRAM response delayed by 5 cycles

        delay_cycles = 5;

        start_command(0, 100);

        check_identity(3);


        // TEST 4:
        // Start command while busy

        delay_cycles = 2;

        start_command(0, 100);

        wait(busy == 1);

        repeat (3)
            @(negedge clk);

        // Deliberately change configuration
        // and issue another start

        weight_base = 500;
        act_base = 600;

        num_vectors = 1;
        num_k_tiles = 3;

        start = 1;

        @(negedge clk);

        start = 0;

        // Original computation must be correct

        check_identity(4);


        // TEST 5:
        // Reset during computation

        delay_cycles = 5;

        start_command(0, 100);

        wait(busy == 1);

        repeat (5)
            @(negedge clk);

        rst = 1;

        repeat (3)
            @(negedge clk);

        tests = tests + 1;

        if (busy === 1'b0 &&
            done === 1'b0 &&
            error === 1'b0)
        begin

            passed = passed + 1;

            $display(
                "PASS: Boundary test 5 - Reset"
            );

        end

        else begin

            errors = errors + 1;

            $display(
                "FAIL: Reset during computation"
            );

        end

        rst = 0;


        // TEST 6:
        // Recovery after interrupted computation

        delay_cycles = 0;

        start_command(0, 100);

        check_identity(6);


        // TEST 7:
        // Highest valid SRAM addresses

        // Weights: addresses 4088-4091
        // Activations: addresses 4092-4095

        load_memory(4088, 4092);

        start_command(4088, 4092);

        check_identity(7);


        // TEST 8:
        // Incomplete K dimension
        // Actual K = 3, padded K = 4

        mem[200] = 32'h00000001;
        mem[201] = 32'h00000100;
        mem[202] = 32'h00010000;
        mem[203] = 32'h00000000;

        mem[300] = 32'h00030201;
        mem[301] = 32'h00070605;
        mem[302] = 32'h000B0A09;
        mem[303] = 32'h000F0E0D;

        start_command(200, 300);

        wait(done == 1);

        @(negedge clk);

        tests = tests + 1;

        begin : padding_check

            integer local_errors;
            integer expected;

            local_errors = 0;

            if (error !== 1'b0)
                local_errors = local_errors + 1;

            for (r = 0; r < 4; r = r + 1)
            begin

                result_addr = r;

                #1;

                for (c = 0; c < 4; c = c + 1)
                begin

                    actual =
                        result_out[c*32 +: 32];

                    if (c == 3)

                        expected = 0;

                    else

                        expected = r*4 + c + 1;

                    if (actual !== expected)
                    begin

                        local_errors =
                            local_errors + 1;

                        $display(
                            "FAIL: Padding row=%0d col=%0d",
                            r, c
                        );

                    end
                end
            end

            if (local_errors == 0)
            begin

                passed = passed + 1;

                $display(
                    "PASS: Boundary test 8 - Padding"
                );

            end

            else

                errors = errors + local_errors;

        end


        // TEST 9:
        // Consecutive computation after padding

        start_command(0, 100);

        check_identity(9);


        // Final summary

        $display("--------------------------------");

        $display("NPU BOUNDARY TEST SUMMARY");

        $display("Total tests  = %0d", tests);

        $display("Passed tests = %0d", passed);

        $display("Failed tests = %0d",
                 tests - passed);

        $display("Errors       = %0d", errors);

        $display("--------------------------------");


        if (errors == 0 && passed == tests)

            $display(
                "ALL NPU BOUNDARY TESTS PASSED"
            );

        else

            $display(
                "ERROR: NPU BOUNDARY TESTS FAILED"
            );

        $finish;

    end


    // Timeout protection

    initial begin

        #1000000;

        $display("ERROR: Boundary test timeout");

        $finish;

    end

endmodule