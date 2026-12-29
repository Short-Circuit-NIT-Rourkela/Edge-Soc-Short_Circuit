`timescale 1ns / 1ps

module tb_pe;

    reg clk = 0;
    reg rst;

    reg weight_load;
    reg signed [7:0] weight_in;

    reg signed [7:0] act_in;
    reg act_valid_in;

    reg signed [31:0] psum_in;
    reg psum_valid_in;

    wire signed [7:0] act_out;
    wire act_valid_out;

    wire signed [31:0] psum_out;
    wire psum_valid_out;

    integer errors = 0;

    pe dut (
        .clk(clk),
        .rst(rst),

        .weight_load(weight_load),
        .weight_in(weight_in),

        .act_in(act_in),
        .act_valid_in(act_valid_in),

        .psum_in(psum_in),
        .psum_valid_in(psum_valid_in),

        .act_out(act_out),
        .act_valid_out(act_valid_out),

        .psum_out(psum_out),
        .psum_valid_out(psum_valid_out)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task for loading weight
    task load_weight;

        input signed [7:0] w;

        begin

            @(negedge clk);

            weight_load = 1;
            weight_in = w;

            act_valid_in = 0;
            psum_valid_in = 0;

            @(posedge clk);
            #1;

            if (dut.weight_reg !== w ||
                act_valid_out !== 1'b0 ||
                psum_valid_out !== 1'b0) begin

                $display("FAIL: Weight loading");
                errors = errors + 1;

            end

            else
                $display("PASS: Loaded weight %0d", w);

        end
    endtask

    // Task for checking computation
    task check;

        input signed [7:0] a;
        input signed [31:0] p;

        input av;
        input pv;

        input signed [7:0] expected_act;
        input signed [31:0] expected_psum;

        begin

            @(negedge clk);

            weight_load = 0;

            act_in = a;
            psum_in = p;

            act_valid_in = av;
            psum_valid_in = pv;

            @(posedge clk);
            #1;

            if (
                (act_valid_out !== av) ||
                (psum_valid_out !== (av && pv)) ||
                (av && (act_out !== expected_act)) ||
                ((av && pv) &&
                 (psum_out !== expected_psum))
            ) begin

                $display("FAIL: A=%0d P=%0d",
                         a, p);

                $display("Expected=%0d Actual=%0d",
                         expected_psum, psum_out);

                errors = errors + 1;

            end

            else begin

                $display(
                    "PASS: A=%0d P=%0d OUT=%0d Valid=%b",
                    a, p, psum_out, psum_valid_out
                );

            end
        end
    endtask

    initial begin

        // Initialize inputs
        rst = 1;

        weight_load = 0;
        weight_in = 0;

        act_in = 0;
        act_valid_in = 0;

        psum_in = 0;
        psum_valid_in = 0;

        // Verify reset
        @(posedge clk);
        #1;

        if (act_out !== 8'sd0 ||
            psum_out !== 32'sd0 ||
            dut.weight_reg !== 8'sd0 ||
            act_valid_out !== 1'b0 ||
            psum_valid_out !== 1'b0)
            errors = errors + 1;

        @(negedge clk);
        rst = 0;

        // Test 1: Positive weight
        load_weight(5);

        check(1, 0, 1, 1, 1, 5);
        check(2, 10, 1, 1, 2, 20);
        check(-3, 20, 1, 1, -3, 5);

        // Test 2: Negative weight
        load_weight(-3);

        check(4, 10, 1, 1, 4, -2);
        check(-5, 20, 1, 1, -5, 35);
        check(2, -8, 1, 1, 2, -14);

        // Test 3: Invalid operands
        check(7, 10, 0, 0, 0, 0);
        check(7, 10, 1, 0, 7, 0);
        check(7, 10, 0, 1, 0, 0);

        // Test 4: Boundary conditions
        load_weight(-128);

        check(-128, 0, 1, 1, -128, 16384);
        check(127, 0, 1, 1, 127, -16256);

        // Test 5: Zero weight
        load_weight(0);

        check(100, 50, 1, 1, 100, 50);

        // Final result
        if (errors == 0)
            $display("ALL PE TESTS PASSED");
        else
            $display("PE TEST FAILED: %0d errors",
                     errors);

        $finish;

    end

endmodule
