module router_sync (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       detect_add,
    input  wire [1:0] data_in,
    input  wire       write_enb_reg,
    input  wire       read_enb_0,
    input  wire       read_enb_1,
    input  wire       read_enb_2,
    input  wire       empty_0,
    input  wire       empty_1,
    input  wire       empty_2,
    input  wire       full_0,
    input  wire       full_1,
    input  wire       full_2,
    output wire       vld_out_0,
    output wire       vld_out_1,
    output wire       vld_out_2,
    output reg  [2:0] write_enb,
    output reg        fifo_full,
    output reg        soft_reset_0,
    output reg        soft_reset_1,
    output reg        soft_reset_2
);

    reg [1:0] int_addr;
    reg [4:0] count_0, count_1, count_2;

    // 1. Latch destination address when detect_add is asserted
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            int_addr <= 2'b11;
        else if (detect_add)
            int_addr <= data_in;
    end

    // 2. Generate one-hot write_enb for the selected FIFO
    always @(*) begin
        if (write_enb_reg) begin
            case (int_addr)
                2'b00:   write_enb = 3'b001;
                2'b01:   write_enb = 3'b010;
                2'b10:   write_enb = 3'b100;
                default: write_enb = 3'b000;
            endcase
        end else begin
            write_enb = 3'b000;
        end
    end

    // 3. Mux the selected FIFO's full status
    always @(*) begin
        case (int_addr)
            2'b00:   fifo_full = full_0;
            2'b01:   fifo_full = full_1;
            2'b10:   fifo_full = full_2;
            default: fifo_full = 1'b0;
        endcase
    end

    // 4. Valid output flags indicate data is waiting in each FIFO
    assign vld_out_0 = ~empty_0;
    assign vld_out_1 = ~empty_1;
    assign vld_out_2 = ~empty_2;

    // 5. 30-cycle timeout counters for soft_reset_0, 1, and 2
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count_0      <= 5'd0;
            soft_reset_0 <= 1'b0;
        end else if (!vld_out_0 || read_enb_0) begin
            count_0      <= 5'd0;
            soft_reset_0 <= 1'b0;
        end else if (count_0 == 5'd29) begin
            count_0      <= 5'd0;
            soft_reset_0 <= 1'b1;
        end else begin
            count_0      <= count_0 + 5'd1;
            soft_reset_0 <= 1'b0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count_1      <= 5'd0;
            soft_reset_1 <= 1'b0;
        end else if (!vld_out_1 || read_enb_1) begin
            count_1      <= 5'd0;
            soft_reset_1 <= 1'b0;
        end else if (count_1 == 5'd29) begin
            count_1      <= 5'd0;
            soft_reset_1 <= 1'b1;
        end else begin
            count_1      <= count_1 + 5'd1;
            soft_reset_1 <= 1'b0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count_2      <= 5'd0;
            soft_reset_2 <= 1'b0;
        end else if (!vld_out_2 || read_enb_2) begin
            count_2      <= 5'd0;
            soft_reset_2 <= 1'b0;
        end else if (count_2 == 5'd29) begin
            count_2      <= 5'd0;
            soft_reset_2 <= 1'b1;
        end else begin
            count_2      <= count_2 + 5'd1;
            soft_reset_2 <= 1'b0;
        end
    end

endmodule