module router_fsm (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       pkt_valid,
    input  wire       parity_done,
    input  wire [1:0] data_in,
    input  wire       soft_reset_0,
    input  wire       soft_reset_1,
    input  wire       soft_reset_2,
    input  wire       fifo_full,
    input  wire       low_pkt_valid,
    input  wire       fifo_empty_0,
    input  wire       fifo_empty_1,
    input  wire       fifo_empty_2,
    output wire       busy,
    output wire       detect_add,
    output wire       ld_state,
    output wire       laf_state,
    output wire       full_state,
    output wire       write_enb_reg,
    output wire       rst_int_reg,
    output wire       lfd_state
);

    parameter DECODE_ADDRESS    = 3'b000,
              LOAD_FIRST_DATA   = 3'b001,
              LOAD_DATA         = 3'b010,
              LOAD_PARITY       = 3'b011,
              FIFO_FULL_STATE   = 3'b100,
              LOAD_AFTER_FULL   = 3'b101,
              WAIT_TILL_EMPTY   = 3'b110,
              CHECK_PARITY_ERROR= 3'b111;

    reg [2:0] state, next_state;
    reg [1:0] addr;

    // Latch destination address during DECODE_ADDRESS
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            addr <= 2'b11;
        else if (detect_add)
            addr <= data_in;
    end

    // State Register with Watchdog Soft-Reset Handling
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= DECODE_ADDRESS;
        else if ((soft_reset_0 && addr == 2'b00) ||
                 (soft_reset_1 && addr == 2'b01) ||
                 (soft_reset_2 && addr == 2'b10))
            state <= DECODE_ADDRESS;
        else
            state <= next_state;
    end

    // Next-State Combinational Logic
    always @(*) begin
        next_state = state;
        case (state)
            DECODE_ADDRESS: begin
                if ((pkt_valid && (data_in == 2'b00) && fifo_empty_0) ||
                    (pkt_valid && (data_in == 2'b01) && fifo_empty_1) ||
                    (pkt_valid && (data_in == 2'b10) && fifo_empty_2))
                    next_state = LOAD_FIRST_DATA;
                else if ((pkt_valid && (data_in == 2'b00) && !fifo_empty_0) ||
                         (pkt_valid && (data_in == 2'b01) && !fifo_empty_1) ||
                         (pkt_valid && (data_in == 2'b10) && !fifo_empty_2))
                    next_state = WAIT_TILL_EMPTY;
                else
                    next_state = DECODE_ADDRESS;
            end

            LOAD_FIRST_DATA: begin
                next_state = LOAD_DATA;
            end

            LOAD_DATA: begin
                if (fifo_full)
                    next_state = FIFO_FULL_STATE;
                else if (!fifo_full && !pkt_valid)
                    next_state = LOAD_PARITY;
                else
                    next_state = LOAD_DATA;
            end

            LOAD_PARITY: begin
                next_state = CHECK_PARITY_ERROR;
            end

            FIFO_FULL_STATE: begin
                if (!fifo_full)
                    next_state = LOAD_AFTER_FULL;
                else
                    next_state = FIFO_FULL_STATE;
            end

            LOAD_AFTER_FULL: begin
                if (!parity_done && !low_pkt_valid)
                    next_state = LOAD_DATA;
                else if (!parity_done && low_pkt_valid)
                    next_state = LOAD_PARITY;
                else if (parity_done)
                    next_state = DECODE_ADDRESS;
            end

            WAIT_TILL_EMPTY: begin
                if ((fifo_empty_0 && (addr == 2'b00)) ||
                    (fifo_empty_1 && (addr == 2'b01)) ||
                    (fifo_empty_2 && (addr == 2'b10)))
                    next_state = LOAD_FIRST_DATA;
                else
                    next_state = WAIT_TILL_EMPTY;
            end

            CHECK_PARITY_ERROR: begin
                if (fifo_full)
                    next_state = FIFO_FULL_STATE;
                else
                    next_state = DECODE_ADDRESS;
            end

            default: next_state = DECODE_ADDRESS;
        endcase
    end

    // Output Control Assignments
    assign detect_add    = (state == DECODE_ADDRESS);
    assign lfd_state     = (state == LOAD_FIRST_DATA);
    assign ld_state      = (state == LOAD_DATA);
    assign full_state    = (state == FIFO_FULL_STATE);
    assign laf_state     = (state == LOAD_AFTER_FULL);
    assign rst_int_reg   = (state == CHECK_PARITY_ERROR);
    assign write_enb_reg = (state == LOAD_DATA) || (state == LOAD_PARITY) || (state == LOAD_AFTER_FULL);
    assign busy          = (state == LOAD_FIRST_DATA) || (state == LOAD_PARITY) ||
                           (state == FIFO_FULL_STATE) || (state == LOAD_AFTER_FULL) ||
                           (state == WAIT_TILL_EMPTY) || (state == CHECK_PARITY_ERROR);

endmodule