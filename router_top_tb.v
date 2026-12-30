`timescale 1ns / 1ps

module router_top_tb;

    reg        clk, rst_n;
    reg        read_enb_0, read_enb_1, read_enb_2;
    reg  [7:0] data_in;
    reg        pkt_valid;

    wire [7:0] data_out_0, data_out_1, data_out_2;
    wire       vld_out_0, vld_out_1, vld_out_2;
    wire       err, busy;

    router_top uut (
        .clk(clk), .rst_n(rst_n),
        .read_enb_0(read_enb_0), .read_enb_1(read_enb_1), .read_enb_2(read_enb_2),
        .data_in(data_in), .pkt_valid(pkt_valid),
        .data_out_0(data_out_0), .data_out_1(data_out_1), .data_out_2(data_out_2),
        .vld_out_0(vld_out_0), .vld_out_1(vld_out_1), .vld_out_2(vld_out_2),
        .err(err), .busy(busy)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Task to send a complete packet with auto-calculated XOR parity
    task send_packet(input [1:0] dest_addr, input [5:0] payload_len, input corrupt_parity);
        reg [7:0] header, payload, parity;
        integer i;
        begin
            @(negedge clk);
            wait (!busy);
            header    = {payload_len, dest_addr};
            parity    = 8'h00 ^ header;
            pkt_valid = 1'b1;
            data_in   = header;

            @(negedge clk);
            wait (!busy);

            for (i = 0; i < payload_len; i = i + 1) begin
                @(negedge clk);
                wait (!busy);
                payload = 8'h10 + i[7:0];
                data_in = payload;
                parity  = parity ^ payload;
            end

            @(negedge clk);
            wait (!busy);
            pkt_valid = 1'b0;
            data_in   = corrupt_parity ? ~parity : parity;
        end
    endtask

    initial begin
        $dumpfile("sim/router_top.vcd");
        $dumpvars(0, router_top_tb);

        rst_n = 0; pkt_valid = 0; data_in = 8'h00;
        {read_enb_0, read_enb_1, read_enb_2} = 3'b000;
        #15 rst_n = 1;

        // 1. Send valid 4-byte packet to Port 0 and read it out
        send_packet(2'b00, 6'd4, 1'b0);
        wait (vld_out_0);
        @(negedge clk) read_enb_0 = 1'b1;
        wait (!vld_out_0);
        @(negedge clk) read_enb_0 = 1'b0;

        // 2. Send valid 3-byte packet to Port 1 and read it out
        send_packet(2'b01, 6'd3, 1'b0);
        wait (vld_out_1);
        @(negedge clk) read_enb_1 = 1'b1;
        wait (!vld_out_1);
        @(negedge clk) read_enb_1 = 1'b0;

        // 3. Send packet with corrupted parity to Port 2 (expect err = 1)
        send_packet(2'b10, 6'd2, 1'b1);
        wait (vld_out_2);
        @(negedge clk) read_enb_2 = 1'b1;
        wait (!vld_out_2);
        @(negedge clk) read_enb_2 = 1'b0;

        #30 $finish;
    end

endmodule