`timescale 1ns / 1ps

module router_fifo_tb;

    reg        clk, rst_n, soft_reset, write_enb, read_enb, lfd_state;
    reg  [7:0] data_in;
    wire [7:0] data_out;
    wire       empty, full;

    router_fifo uut (
        .clk(clk), .rst_n(rst_n), .soft_reset(soft_reset),
        .write_enb(write_enb), .read_enb(read_enb), .lfd_state(lfd_state),
        .data_in(data_in), .data_out(data_out), .empty(empty), .full(full)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    integer k;

    initial begin
        $dumpfile("sim/router_fifo.vcd");
        $dumpvars(0, router_fifo_tb);

        // Reset
        rst_n = 0; soft_reset = 0; write_enb = 0; read_enb = 0;
        lfd_state = 0; data_in = 8'h00;
        #15 rst_n = 1;

        // Write a 4-byte payload packet to Port 1: Header = {6'd4, 2'b01} = 8'h11
        @(negedge clk);
        lfd_state = 1;
        @(negedge clk);
        write_enb = 1;
        data_in   = {6'd4, 2'b01}; // Header byte (length = 4, addr = 01)
        lfd_state = 0;

        // Write 4 payload bytes
        for (k = 1; k <= 4; k = k + 1) begin
            @(negedge clk);
            data_in = 8'hA0 + k[7:0];
        end

        // Write 1 parity byte
        @(negedge clk);
        data_in = 8'hFF;

        @(negedge clk);
        write_enb = 0;

        // Read the entire packet back out
        @(negedge clk);
        read_enb = 1;
        repeat (7) @(negedge clk);
        read_enb = 0;

        #20 $finish;
    end

endmodule