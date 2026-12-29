`timescale 1ns/1ps

module tb_accum_buffer;

    reg clk = 0;
    reg rst;

    reg wr_valid;
    reg first_tile;

    reg [1:0] wr_addr;
    reg [1:0] rd_addr;

    reg [127:0] partial_in;

    wire [127:0] result_out;

    integer errors = 0;

    accum_buffer #(
        .N(4),
        .DEPTH(4)
    ) dut (
        .clk(clk),
        .rst(rst),

        .wr_valid(wr_valid),
        .first_tile(first_tile),

        .wr_addr(wr_addr),
        .partial_in(partial_in),

        .rd_addr(rd_addr),
        .result_out(result_out)
    );

    always #5 clk = ~clk;


    task write_vector;

        input [1:0] addr;
        input first;

        input signed [31:0] p0;
        input signed [31:0] p1;
        input signed [31:0] p2;
        input signed [31:0] p3;

        begin

            @(negedge clk);

            wr_valid = 1;
            first_tile = first;

            wr_addr = addr;

            partial_in = {p3,p2,p1,p0};

            @(posedge clk);
            #1;

            wr_valid = 0;

        end

    endtask


    task check_vector;

        input [1:0] addr;

        input signed [31:0] e0;
        input signed [31:0] e1;
        input signed [31:0] e2;
        input signed [31:0] e3;

        begin

            rd_addr = addr;

            #1;

            if (result_out !== {e3,e2,e1,e0})
            begin

                errors = errors + 1;

                $display("FAIL: Address %0d", addr);

            end

            else begin

                $display(
                    "PASS: Addr=%0d Result=%0d %0d %0d %0d",
                    addr,
                    $signed(result_out[31:0]),
                    $signed(result_out[63:32]),
                    $signed(result_out[95:64]),
                    $signed(result_out[127:96])
                );

            end
        end

    endtask


    initial begin

        rst = 1;

        wr_valid = 0;
        first_tile = 0;

        wr_addr = 0;
        rd_addr = 0;

        partial_in = 0;

        @(posedge clk);
        #1;

        @(negedge clk);
        rst = 0;


        // Test 1: Reset
        check_vector(0, 0, 0, 0, 0);


        // Test 2: First K tile
        write_vector(0, 1, 16, 12, 12, 8);
        write_vector(1, 1, 12, 8, 8, 8);

        check_vector(0, 16, 12, 12, 8);
        check_vector(1, 12, 8, 8, 8);


        // Test 3: Second K tile
        write_vector(0, 0, 40, 28, 28, 24);
        write_vector(1, 0, 18, 12, 12, 12);

        check_vector(0, 56, 40, 40, 32);
        check_vector(1, 30, 20, 20, 20);


        // Test 4: Negative partial sums
        write_vector(2, 1, -10, 20, -30, 40);
        write_vector(2, 0, 5, -10, 15, -20);

        check_vector(2, -5, 10, -15, 20);


        // Test 5: Lane independence
        write_vector(3, 1, -1, 10, 20, 30);
        write_vector(3, 0, 1, 0, 0, 0);

        check_vector(3, 0, 10, 20, 30);


        // Test 6: New computation
        // First tile overwrites old result
        write_vector(0, 1, 1, 2, 3, 4);

        check_vector(0, 1, 2, 3, 4);


        // Test 7: Address independence
        check_vector(1, 30, 20, 20, 20);


        if (errors == 0)

            $display("ALL ACCUMULATION TESTS PASSED");

        else

            $display("FAILED: %0d errors", errors);

        $finish;

    end

endmodule