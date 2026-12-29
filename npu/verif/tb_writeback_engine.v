`timescale 1ns/1ps

module tb_writeback_engine;

    reg clk = 0;
    reg rst;
    reg start;

    reg [11:0] output_base;
    reg [15:0] num_words;

    wire busy;
    wire done;

    reg [31:0] data_in;
    reg data_valid;

    wire data_ready;

    wire wr_en;
    wire [11:0] wr_addr;
    wire [31:0] wr_data;

    reg wr_ready;

    integer count = 0;
    integer errors = 0;

    reg [31:0] mem [0:4095];


    writeback_engine DUT (
        .clk(clk),
        .rst(rst),

        .start(start),
        .output_base(output_base),
        .num_words(num_words),

        .busy(busy),
        .done(done),

        .data_in(data_in),
        .data_valid(data_valid),
        .data_ready(data_ready),

        .wr_en(wr_en),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .wr_ready(wr_ready)
    );


    always #5 clk = ~clk;


    always @(posedge clk) begin

        if (!rst && wr_en && wr_ready)
        begin

            mem[wr_addr] <= wr_data;

            if (wr_addr != 100 + count)
                errors = errors + 1;

            count = count + 1;

        end
    end


    task send_word;

        input [31:0] word;
        input integer stall_cycles;

        begin

            @(negedge clk);

            data_in = word;
            data_valid = 1;

            wr_ready = 0;

            repeat (stall_cycles)
                @(negedge clk);

            wr_ready = 1;

            @(posedge clk);
            #1;

            @(negedge clk);

            data_valid = 0;

        end
    endtask


    initial begin

        rst = 1;
        start = 0;

        output_base = 100;
        num_words = 4;

        data_in = 0;
        data_valid = 0;

        wr_ready = 0;

        @(posedge clk);
        #1;

        @(negedge clk);

        rst = 0;
        start = 1;

        @(negedge clk);

        start = 0;


        send_word(32'h04030201, 0);
        send_word(32'h08070605, 2);
        send_word(32'h0C0B0A09, 1);
        send_word(32'h100F0E0D, 3);


        if (mem[100] !== 32'h04030201)
            errors = errors + 1;

        if (mem[101] !== 32'h08070605)
            errors = errors + 1;

        if (mem[102] !== 32'h0C0B0A09)
            errors = errors + 1;

        if (mem[103] !== 32'h100F0E0D)
            errors = errors + 1;

        if (count != 4 || busy != 0)
            errors = errors + 1;


        if (errors == 0)

            $display("WRITEBACK TEST PASSED");

        else

            $display("WRITEBACK TEST FAILED");

        $finish;

    end


    initial begin

        #10000;

        $display("Timeout");

    end

endmodule