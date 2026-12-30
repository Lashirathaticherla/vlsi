module router_top (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       read_enb_0,
    input  wire       read_enb_1,
    input  wire       read_enb_2,
    input  wire [7:0] data_in,
    input  wire       pkt_valid,
    output wire [7:0] data_out_0,
    output wire [7:0] data_out_1,
    output wire [7:0] data_out_2,
    output wire       vld_out_0,
    output wire       vld_out_1,
    output wire       vld_out_2,
    output wire       err,
    output wire       busy
);

    wire [2:0] write_enb;
    wire [7:0] dout;
    wire       soft_reset_0, soft_reset_1, soft_reset_2;
    wire       empty_0, empty_1, empty_2;
    wire       full_0, full_1, full_2;
    wire       lfd_state, detect_add, ld_state, laf_state, full_state;
    wire       write_enb_reg, rst_int_reg, parity_done, low_pkt_valid, fifo_full;

    // 3 Output FIFOs
    router_fifo FIFO_0 (
        .clk(clk), .rst_n(rst_n), .soft_reset(soft_reset_0),
        .write_enb(write_enb[0]), .read_enb(read_enb_0), .lfd_state(lfd_state),
        .data_in(dout), .data_out(data_out_0), .empty(empty_0), .full(full_0)
    );

    router_fifo FIFO_1 (
        .clk(clk), .rst_n(rst_n), .soft_reset(soft_reset_1),
        .write_enb(write_enb[1]), .read_enb(read_enb_1), .lfd_state(lfd_state),
        .data_in(dout), .data_out(data_out_1), .empty(empty_1), .full(full_1)
    );

    router_fifo FIFO_2 (
        .clk(clk), .rst_n(rst_n), .soft_reset(soft_reset_2),
        .write_enb(write_enb[2]), .read_enb(read_enb_2), .lfd_state(lfd_state),
        .data_in(dout), .data_out(data_out_2), .empty(empty_2), .full(full_2)
    );

    // Synchronizer
    router_sync SYNCHRONIZER (
        .clk(clk), .rst_n(rst_n), .detect_add(detect_add), .data_in(data_in[1:0]),
        .write_enb_reg(write_enb_reg),
        .read_enb_0(read_enb_0), .read_enb_1(read_enb_1), .read_enb_2(read_enb_2),
        .empty_0(empty_0), .empty_1(empty_1), .empty_2(empty_2),
        .full_0(full_0), .full_1(full_1), .full_2(full_2),
        .vld_out_0(vld_out_0), .vld_out_1(vld_out_1), .vld_out_2(vld_out_2),
        .write_enb(write_enb), .fifo_full(fifo_full),
        .soft_reset_0(soft_reset_0), .soft_reset_1(soft_reset_1), .soft_reset_2(soft_reset_2)
    );

    // FSM Controller
    router_fsm FSM (
        .clk(clk), .rst_n(rst_n), .pkt_valid(pkt_valid), .parity_done(parity_done),
        .data_in(data_in[1:0]),
        .soft_reset_0(soft_reset_0), .soft_reset_1(soft_reset_1), .soft_reset_2(soft_reset_2),
        .fifo_full(fifo_full), .low_pkt_valid(low_pkt_valid),
        .fifo_empty_0(empty_0), .fifo_empty_1(empty_1), .fifo_empty_2(empty_2),
        .busy(busy), .detect_add(detect_add), .ld_state(ld_state), .laf_state(laf_state),
        .full_state(full_state), .write_enb_reg(write_enb_reg),
        .rst_int_reg(rst_int_reg), .lfd_state(lfd_state)
    );

    // Register Block
    router_reg REGISTER (
        .clk(clk), .rst_n(rst_n), .pkt_valid(pkt_valid), .data_in(data_in),
        .fifo_full(fifo_full), .rst_int_reg(rst_int_reg), .detect_add(detect_add),
        .ld_state(ld_state), .laf_state(laf_state), .full_state(full_state),
        .lfd_state(lfd_state), .parity_done(parity_done),
        .low_pkt_valid(low_pkt_valid), .err(err), .dout(dout)
    );

endmodule