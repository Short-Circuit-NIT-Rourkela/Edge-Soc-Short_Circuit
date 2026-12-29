`timescale 1ns/1ps

module tb_npu_top;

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

    integer errors = 0;
    integer checked = 0;

    integer r, c, k, tile;

    reg signed [7:0] A [0:3][0:7];
    reg signed [7:0] W [0:7][0:3];

    reg signed [31:0] C [0:3][0:3];

    reg signed [31:0] actual;

    integer cycles = 0;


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


    sram_model MEMORY (
        .clk(clk),
        .rst(rst),

        .rd_en(rd_en),
        .rd_addr(rd_addr),

        .rd_data(rd_data),
        .rd_valid(rd_valid)
    );


    always #5 clk = ~clk;


    always @(posedge clk) begin

        if (rst)
            cycles <= 0;

        else if (busy)
            cycles <= cycles + 1;

    end


    initial begin

        rst = 1;
        start = 0;

        weight_base = 0;
        act_base = 8;

        num_k_tiles = 2;
        num_vectors = 4;

        result_addr = 0;


        // Initialize activation matrix

        for (k = 0; k < 8; k = k + 1)
        begin

            A[0][k] = k + 1;

            A[1][k] = (k < 4) ? 2 : 3;

            A[2][k] = -(k + 1);

            A[3][k] = 0;

        end


        // Initialize weight matrix

        for (k = 0; k < 8; k = k + 1)
        begin

            case (k % 4)

                0: begin
                    W[k][0] = 1;
                    W[k][1] = 0;
                    W[k][2] = 1;
                    W[k][3] = 2;
                end

                1: begin
                    W[k][0] = 2;
                    W[k][1] = 1;
                    W[k][2] = 0;
                    W[k][3] = 1;
                end

                2: begin
                    W[k][0] = 1;
                    W[k][1] = 2;
                    W[k][2] = 1;
                    W[k][3] = 0;
                end

                3: begin
                    W[k][0] = 2;
                    W[k][1] = 1;
                    W[k][2] = 2;
                    W[k][3] = 1;
                end

            endcase
        end


        // Independent golden multiplication

        for (r = 0; r < 4; r = r + 1)
        begin

            for (c = 0; c < 4; c = c + 1)
            begin

                C[r][c] = 0;

                for (k = 0; k < 8; k = k + 1)

                    C[r][c] = C[r][c] +
                              A[r][k] * W[k][c];

            end
        end


        // Pack weights into SRAM

        for (k = 0; k < 8; k = k + 1)
        begin

            MEMORY.mem[k] = {
                W[k][3],
                W[k][2],
                W[k][1],
                W[k][0]
            };

        end


        // Pack activations in tile-major order

        for (tile = 0; tile < 2; tile = tile + 1)
        begin

            for (r = 0; r < 4; r = r + 1)
            begin

                MEMORY.mem[8 + tile*4 + r] = {

                    A[r][tile*4 + 3],
                    A[r][tile*4 + 2],
                    A[r][tile*4 + 1],
                    A[r][tile*4]

                };

            end
        end


        // Reset and start computation

        @(posedge clk);
        #1;

        @(negedge clk);

        rst = 0;
        start = 1;

        @(negedge clk);

        start = 0;


        // Wait for complete NPU computation

        wait(done == 1);

        @(negedge clk);

        if (error)
            $display("Configuration error");


        // Read and verify final output matrix

        for (r = 0; r < 4; r = r + 1)
        begin

            result_addr = r;

            #1;

            $write("Row %0d: ", r);

            for (c = 0; c < 4; c = c + 1)
            begin

                actual =
                    result_out[c*32 +: 32];

                $write("%0d ", actual);

                checked = checked + 1;

                if (actual !== C[r][c])
                begin

                    errors = errors + 1;

                    $display(
                        "FAIL: C[%0d][%0d]",
                        r, c
                    );

                    $display(
                        "Expected=%0d Actual=%0d",
                        C[r][c], actual
                    );

                end

            end

            $display("");

        end


        $display("Results checked = %0d", checked);

        $display("Busy cycles = %0d", cycles);


        if (errors == 0 && checked == 16)

            $display("COMPLETE NPU TEST PASSED");

        else

            $display("FAILED: %0d errors", errors);

        $finish;

    end


    // Timeout protection

    initial begin

        #100000;

        $display("NPU simulation timeout");

    end

endmodule