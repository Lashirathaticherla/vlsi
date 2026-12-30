module router_reg (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       pkt_valid,
    input  wire [7:0] data_in,
    input  wire       fifo_full,
    input  wire       rst_int_reg,
    input  wire       detect_add,
    input  wire       ld_state,
    input  wire       laf_state,
    input  wire       full_state,
    input  wire       lfd_state,
    output reg        parity_done,
    output reg        low_pkt_valid,
    output reg        err,
    output reg  [7:0] dout
);

    reg [7:0] hold_header_byte;
    reg [7:0] fifo_full_state_byte;
    reg [7:0] internal_parity;
    reg [7:0] packet_parity;

    // 1. Data Output Register (dout)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dout                 <= 8'h00;
            hold_header_byte     <= 8'h00;
            fifo_full_state_byte <= 8'h00;
        end else begin
            if (detect_add && pkt_valid && (data_in[1:0] != 2'b11))
                hold_header_byte <= data_in;
            else if (lfd_state)
                dout <= hold_header_byte;
            else if (ld_state && !fifo_full)
                dout <= data_in;
            else if (ld_state && fifo_full)
                fifo_full_state_byte <= data_in;
            else if (laf_state)
                dout <= fifo_full_state_byte;
        end
    end

    // 2. Parity Done Flag
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            parity_done <= 1'b0;
        else if (detect_add)
            parity_done <= 1'b0;
        else if ((ld_state && !fifo_full && !pkt_valid) ||
                 (laf_state && low_pkt_valid && !parity_done))
            parity_done <= 1'b1;
    end

    // 3. Low Packet Valid Flag (Captures end of packet during FIFO full)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            low_pkt_valid <= 1'b0;
        else if (rst_int_reg)
            low_pkt_valid <= 1'b0;
        else if (ld_state && !pkt_valid)
            low_pkt_valid <= 1'b1;
    end

    // 4. Running XOR Parity Calculation
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            internal_parity <= 8'h00;
        else if (detect_add)
            internal_parity <= 8'h00;
        else if (lfd_state)
            internal_parity <= internal_parity ^ hold_header_byte;
        else if (ld_state && pkt_valid && !full_state)
            internal_parity <= internal_parity ^ data_in;
    end

    // 5. Capture Incoming Packet Parity Byte
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            packet_parity <= 8'h00;
        else if (detect_add)
            packet_parity <= 8'h00;
        else if ((ld_state && !pkt_valid && !fifo_full) ||
                 (laf_state && low_pkt_valid && !parity_done))
            packet_parity <= data_in;
    end

    // 6. Parity Error Flag
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            err <= 1'b0;
        else if (rst_int_reg) begin
            if (internal_parity != packet_parity)
                err <= 1'b1;
            else
                err <= 1'b0;
        end
    end

endmodule