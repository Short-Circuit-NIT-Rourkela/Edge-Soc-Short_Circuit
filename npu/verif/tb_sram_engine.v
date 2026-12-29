`timescale 1ns/1ps

module tb_sram_engine;

    reg clk = 0;
    reg rst;

    reg start;

    reg [11:0] weight_base;
    reg [11:0] act_base;

    reg [15:0] num_vectors;

    wire busy;
    wire done;

    wire rd_en;
    wire [11:0] rd_addr;

    wire [31:0] rd_data;
    wire rd_valid;

    wire [127:0] weights;
    wire weight_load;

    wire [31:0] activations;
    wire activation_valid;

    integer errors = 0;
    integer act_received = 0;
    integer weights_loaded = 0;

    reg [31:0] expected_act [0:3];


    sram_engine ENGINE (
        .clk(clk),
        .rst(rst),

        .start(start),
        .weight_base(weight_base),
        .act_base(act_base),
        .num_vectors(num_vectors),

        .busy(busy),
        .done(done),

        .rd_en(rd_en),
        .rd_addr(rd_addr),

        .rd_data(rd_data),
        .rd_valid(rd_valid),

        .weights(weights),
        .weight_load(weight_load),

        .activations(activations),
        .activation_valid(activation_valid)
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


    // Monitor datapath transfers

    always @(posedge clk) begin

        if (!rst) begin

            if (weight_load) begin

                weights_loaded =
                    weights_loaded + 1;

                if (weights !== {
                    32'h01000102,
                    32'h02010001,
                    32'h01020100,
                    32'h01000201
                })
                begin

                    errors = errors + 1;

                    $display("FAIL: Weights");

                end

                else

                    $display("PASS: Weights loaded");

            end


            if (activation_valid) begin

                if (act_received >= 4) begin

                    errors = errors + 1;

                    $display("FAIL: Extra vector");

                end

                else if (
                    activations !==
                    expected_act[act_received]
                )
                begin

                    errors = errors + 1;

                    $display("FAIL: Activation");

                end

                else begin

                    $display(
                        "PASS: Activation %0d = %h",
                        act_received,
                        activations
                    );

                end

                act_received = act_received + 1;

            end

        end
    end


    initial begin

        rst = 1;
        start = 0;

        weight_base = 0;
        act_base = 4;

        num_vectors = 4;


        // Initialize SRAM weights

        MEMORY.mem[0] = 32'h01000201;
        MEMORY.mem[1] = 32'h01020100;
        MEMORY.mem[2] = 32'h02010001;
        MEMORY.mem[3] = 32'h01000102;


        // Initialize SRAM activations

        MEMORY.mem[4] = 32'h04030201;
        MEMORY.mem[5] = 32'h08070605;
        MEMORY.mem[6] = 32'h0C0B0A09;
        MEMORY.mem[7] = 32'h100F0E0D;


        expected_act[0] = 32'h04030201;
        expected_act[1] = 32'h08070605;
        expected_act[2] = 32'h0C0B0A09;
        expected_act[3] = 32'h100F0E0D;


        // Reset

        @(posedge clk);
        #1;

        @(negedge clk);
        rst = 0;
        start = 1;

        @(negedge clk);
        start = 0;


        // Wait for transfer completion

        wait(done == 1);

        @(negedge clk);

        if (
            errors == 0 &&
            act_received == 4 &&
            weights_loaded == 1 &&
            busy == 0
        )

            $display("SRAM ENGINE TEST PASSED");

        else

            $display("SRAM ENGINE TEST FAILED");

        $finish;

    end


    // Timeout protection

    initial begin

        #5000;

        $display("Simulation timeout");

    end

endmodule