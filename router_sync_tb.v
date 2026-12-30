`timescale 1ns / 1ps

module router_sync_tb;

    reg        clk, rst_n, detect_add, write_enb_reg;
    reg  [1:0] data_in;
    reg        read_enb_0, read_enb_1, read_enb_2;
    reg        empty_0, empty_1, empty_2;
    reg        full_0, full_1, full_2;

    wire       vld_out_0, vld_out_1, vld_out_2;
    wire [2:0] write_enb;
    wire       fifo_full;
    wire       soft_reset_0, soft_reset_1, soft_reset_2;

    router_sync uut (
        .clk(clk), .rst_n(rst_n), .detect_add(detect_add), .data_in(data_in),
        .write_enb_reg(write_enb_reg),
        .read_enb_0(read_enb_0), .read_enb_1(read_enb_1), .read_enb_2(read_enb_2),
        .empty_0(empty_0), .empty_1(empty_1), .empty_2(empty_2),
        .full_0(full_0), .full_1(full_1), .full_2(full_2),
        .vld_out_0(vld_out_0), .vld_out_1(vld_out_1), .vld_out_2(vld_out_2),
        .write_enb(write_enb), .fifo_full(fifo_full),
        .soft_reset_0(soft_reset_0), .soft_reset_1(soft_reset_1), .soft_reset_2(soft_reset_2)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/router_sync.vcd");
        $dumpvars(0, router_sync_tb);

        // Reset & initial idle values
        rst_n = 0; detect_add = 0; write_enb_reg = 0; data_in = 2'b00;
        {read_enb_0, read_enb_1, read_enb_2} = 3'b000;
        {empty_0, empty_1, empty_2}          = 3'b111;
        {full_0, full_1, full_2}             = 3'b010; // Simulate FIFO 1 full
        #15 rst_n = 1;

        // Test 1: Select Destination Port 1 (addr = 01)
        @(negedge clk);
        detect_add = 1; data_in = 2'b01;
        @(negedge clk);
        detect_add = 0; write_enb_reg = 1; // Expect write_enb = 3'b010, fifo_full = 1

        // Test 2: Trigger 30-cycle timeout on Port 1 (empty_1 = 0, read_enb_1 = 0)
        @(negedge clk);
        empty_1 = 0;
        repeat (32) @(negedge clk); // Expect soft_reset_1 pulse at cycle 30

        #20 $finish;
    end

endmodule