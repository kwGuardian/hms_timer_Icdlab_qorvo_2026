module button_conditioning_unit #(
    parameter integer P_DEBOUNCE_COUNT     = 10,
    parameter integer P_DOUBLE_CLICK_COUNT = 300
)(
    input wire       clk,
    input wire       rst_n,
    input wire       tick_1khz,
    input wire [1:0] current_state,

    input wire       sel_in,
    input wire       up_in,
    input wire       down_in,

    output wire      sel_tick,
    output wire      sel_double_tick,
    output wire      up_tick,
    output wire      down_tick
);
    wire sel_sync;
    wire up_sync;
    wire down_sync;

    wire sel_db;
    wire up_db;
    wire down_db;

    button_synchronizer u_sync_sel (
        .clk         (clk),
        .rst_n       (rst_n),
        .button_in   (sel_in),
        .button_sync (sel_sync)
    );

    button_synchronizer u_sync_up (
        .clk         (clk),
        .rst_n       (rst_n),
        .button_in   (up_in),
        .button_sync (up_sync)
    );

    button_synchronizer u_sync_down (
        .clk         (clk),
        .rst_n       (rst_n),
        .button_in   (down_in),
        .button_sync (down_sync)
    );

    debounce_filter #(
        .P_DEBOUNCE_COUNT (P_DEBOUNCE_COUNT)
    ) u_debounce_sel (
        .clk         (clk),
        .rst_n       (rst_n),
        .tick_1khz   (tick_1khz),
        .button_sync (sel_sync),
        .button_db   (sel_db)
    );

    debounce_filter #(
        .P_DEBOUNCE_COUNT (P_DEBOUNCE_COUNT)
    ) u_debounce_up (
        .clk         (clk),
        .rst_n       (rst_n),
        .tick_1khz   (tick_1khz),
        .button_sync (up_sync),
        .button_db   (up_db)
    );

    debounce_filter #(
        .P_DEBOUNCE_COUNT (P_DEBOUNCE_COUNT)
    ) u_debounce_down (
        .clk         (clk),
        .rst_n       (rst_n),
        .tick_1khz   (tick_1khz),
        .button_sync (down_sync),
        .button_db   (down_db)
    );

    edge_detector u_edge_sel (
        .clk         (clk),
        .rst_n       (rst_n),
        .button_db   (sel_db),
        .button_tick (sel_tick)
    );

    edge_detector u_edge_up (
        .clk        (clk),
        .rst_n      (rst_n),
        .button_db  (up_db),
        .button_tick(up_tick)
    );

    edge_detector u_edge_down (
        .clk        (clk),
        .rst_n      (rst_n),
        .button_db  (down_db),
        .button_tick(down_tick)
    );

    double_click #(
        .P_DOUBLE_CLICK_COUNT (P_DOUBLE_CLICK_COUNT)
    ) u_double_click (
        .clk            (clk),
        .rst_n          (rst_n),
        .tick_1khz      (tick_1khz),
        .current_state  (current_state),
        .sel_tick       (sel_tick),
        .sel_double_tick(sel_double_tick)
    );

endmodule
