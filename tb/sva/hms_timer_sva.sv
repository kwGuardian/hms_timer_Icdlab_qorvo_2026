// =============================================================================
// hms_timer_sva - checker SVA muc TOP cho hms_timer (thay the monitor A1-A6 cua
// tb_hms_spec bang assertion chay trong MOI testbench co hms_timer: system, spec,
// wave, random).
//   A1  xung sel/up/down/double/update_en rong 1 clk  (timeout_5s: timeout_5s_sva,
//       tick: clock_divider_sva)
//   A2  sau update_en, chu ky ke tiep o NORMAL
//   A3  h_out < 24, m_out/s_out < 60, khong X/Z
//   A4  bang mux2_1 (v5): NORMAL -> bg_*, dang chinh -> set_*
//   A5  xung phim khong trung tick_1hz (bat bien pha cua kien truc)
//   A6  chu ky tick_1hz = 1 s: kiem trong clock_divider_sva (gan vao u_clock_divider)
//   A7  (moi) timeout trong khoang 5-6 s ke tu khi vao chinh / phim cuoi cung
// =============================================================================
module hms_timer_sva #(
    parameter integer P_DIV_1KHZ = 1000,
    parameter integer P_DIV_1HZ  = 1000
)(
    input logic       clk,
    input logic       rst_sync_n,
    input logic       tick_1hz,
    input logic       sel_tick,
    input logic       sel_double_tick,
    input logic       up_tick,
    input logic       down_tick,
    input logic [1:0] current_state,
    input logic       timeout_5s,
    input logic       update_en,
    input logic [4:0] bg_hour,
    input logic [5:0] bg_min,
    input logic [5:0] bg_sec,
    input logic [4:0] set_hour,
    input logic [5:0] set_min,
    input logic [5:0] set_sec,
    input logic [4:0] h_out,
    input logic [5:0] m_out,
    input logic [5:0] s_out
);
    localparam integer PL_SEC = P_DIV_1KHZ * P_DIV_1HZ;   // so clk / 1 s

    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_sync_n);

    logic        key;
    logic [16:0] out_v;
    logic [16:0] bg_v;
    logic [16:0] set_v;
    assign key   = sel_tick | up_tick | down_tick;
    assign out_v = {h_out, m_out, s_out};
    assign bg_v  = {bg_hour, bg_min, bg_sec};
    assign set_v = {set_hour, set_min, set_sec};

    // A1 -------------------------------------------------------------------
    a_a1_sel:  assert property (sel_tick |=> !sel_tick)               else $error("[SVA A1] sel_tick rong hon 1 clk");
    a_a1_up:   assert property (up_tick |=> !up_tick)                 else $error("[SVA A1] up_tick rong hon 1 clk");
    a_a1_down: assert property (down_tick |=> !down_tick)             else $error("[SVA A1] down_tick rong hon 1 clk");
    a_a1_dbl:  assert property (sel_double_tick |=> !sel_double_tick) else $error("[SVA A1] sel_double_tick rong hon 1 clk");
    a_a1_upd:  assert property (update_en |=> !update_en)             else $error("[SVA A1] update_en rong hon 1 clk");

    // A2 -------------------------------------------------------------------
    a_a2_commit_exit: assert property (update_en |=> current_state == 2'b00)
        else $error("[SVA A2] sau update_en khong ve NORMAL");
    a_a2_commit_in_edit: assert property (update_en |-> current_state != 2'b00)
        else $error("[SVA A2] update_en phat khi dang o NORMAL");

    // A3 -------------------------------------------------------------------
    a_a3_known: assert property (!$isunknown(out_v))
        else $error("[SVA A3] dau ra co X/Z");
    a_a3_range: assert property (h_out <= 5'd23 && m_out <= 6'd59 && s_out <= 6'd59)
        else $error("[SVA A3] dau ra ngoai mien %0d:%0d:%0d", h_out, m_out, s_out);

    // A4 -------------------------------------------------------------------
    a_a4_mux: assert property ((current_state == 2'b00) ? (out_v == bg_v) : (out_v == set_v))
        else $error("[SVA A4] mux2_1 chon sai nguon (state=%0d)", current_state);

    // A5 -------------------------------------------------------------------
    a_a5_phase: assert property (key |-> !tick_1hz)
        else $error("[SVA A5] xung phim trung tick_1hz");

    // A7: thoi gian timeout 5-6 s -------------------------------------------
    // since = so chu ky trong che do chinh ke tu khi vao chinh hoac phim cuoi cung.
    // Phan tich: timeout tai xung tick_1hz thu 6 -> since o chu ky timeout nam trong
    // (5 s, 6 s]. Vi du SYS-11: 23 750 clk tu luc vao den luc ve NORMAL, 1 s = 4000 clk.
    integer since;
    always @(posedge clk or negedge rst_sync_n) begin
        if (!rst_sync_n)                            since <= 0;
        else if (current_state == 2'b00 || key)     since <= 0;
        else                                        since <= since + 1;
    end

    a_a7_not_early: assert property (timeout_5s |-> since > 5 * PL_SEC)
        else $error("[SVA A7] timeout som: %0d clk < 5 s (%0d clk)", since, 5 * PL_SEC);
    a_a7_not_late: assert property (current_state != 2'b00 |-> since <= 6 * PL_SEC)
        else $error("[SVA A7] qua 6 s (%0d clk) khong timeout", 6 * PL_SEC);

    // Cover muc TOP --------------------------------------------------------
    c_top_commit_sel:     cover property (update_en && !timeout_5s);
    c_top_commit_timeout: cover property (update_en && timeout_5s);
    c_top_timeout_nochg:  cover property (timeout_5s && !update_en);
    c_top_midnight:       cover property (tick_1hz && !update_en && bg_v == {5'd23, 6'd59, 6'd59});
    c_top_capture:        cover property (current_state != 2'b00 && $past(current_state) == 2'b00);
endmodule
