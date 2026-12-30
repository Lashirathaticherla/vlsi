`timescale 1ns / 1ps

module router_demux_tb;

    reg        clk;
    reg        rst_n;
    reg        pkt_valid;
    reg  [7:0] data_in;
    wire [7:0] data_out_0;
    wire [7:0] data_out_1;
    wire [7:0] data_out_2;
    wire       err;

    router_demux uut (
        .clk        (clk),
        .rst_n      (rst_n),
        .pkt_valid  (pkt_valid),
        .data_in    (data_in),
        .data_out_0 (data_out_0),
        .data_out_1 (data_out_1),
        .data_out_2 (data_out_2),
        .err        (err)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/router_demux.vcd");
        $dumpvars(0, router_demux_tb);

        rst_n     = 0;
        pkt_valid = 0;
        data_in   = 8'h00;
        #15 rst_n = 1;

        @(negedge clk);
        pkt_valid = 1;
        data_in   = 8'b1010_0100;

        @(negedge clk);
        data_in   = 8'b1100_1001;

        @(negedge clk);
        data_in   = 8'b0111_1110;

        @(negedge clk);
        data_in   = 8'b1111_0011;

        @(negedge clk);
        pkt_valid = 0;
        #20 $finish;
    end

endmodule