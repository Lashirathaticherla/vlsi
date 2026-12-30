module router_fifo (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       soft_reset,
    input  wire       write_enb,
    input  wire       read_enb,
    input  wire       lfd_state,
    input  wire [7:0] data_in,
    output reg  [7:0] data_out,
    output wire       empty,
    output wire       full
);

    reg [8:0] mem [0:15];
    reg [4:0] wr_ptr;
    reg [4:0] rd_ptr;
    reg [6:0] fifo_counter;
    reg       lfd_state_d;
    integer   i;

    // Delay lfd_state by 1 cycle to align with registered data_in
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            lfd_state_d <= 1'b0;
        else
            lfd_state_d <= lfd_state;
    end

    // Full and Empty flags using 5-bit pointers (MSB wrap-around comparison)
    assign empty = (wr_ptr == rd_ptr);
    assign full  = (wr_ptr == {~rd_ptr[4], rd_ptr[3:0]});

    // Write Logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 5'd0;
            for (i = 0; i < 16; i = i + 1)
                mem[i] <= 9'd0;
        end else if (soft_reset) begin
            wr_ptr <= 5'd0;
            for (i = 0; i < 16; i = i + 1)
                mem[i] <= 9'd0;
        end else if (write_enb && !full) begin
            mem[wr_ptr[3:0]] <= {lfd_state_d, data_in};
            wr_ptr           <= wr_ptr + 5'd1;
        end
    end

    // Read Logic & High-Impedance Drive When Packet Finishes
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_ptr   <= 5'd0;
            data_out <= 8'h00;
        end else if (soft_reset) begin
            rd_ptr   <= 5'd0;
            data_out <= 8'hzz;
        end else if (fifo_counter == 7'd0 && data_out != 8'h00) begin
            data_out <= 8'hzz;
        end else if (read_enb && !empty) begin
            data_out <= mem[rd_ptr[3:0]][7:0];
            rd_ptr   <= rd_ptr + 5'd1;
        end
    end

    // Packet Byte Counter (Tracks Header -> Payload -> Parity)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fifo_counter <= 7'd0;
        end else if (soft_reset) begin
            fifo_counter <= 7'd0;
        end else if (read_enb && !empty) begin
            if (mem[rd_ptr[3:0]][8] == 1'b1)
                fifo_counter <= mem[rd_ptr[3:0]][7:2] + 7'd1;
            else if (fifo_counter != 7'd0)
                fifo_counter <= fifo_counter - 7'd1;
        end
    end

endmodule