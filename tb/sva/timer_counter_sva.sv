// =============================================================================
// timer_counter_sva - checker SVA cho controller va edit_value (khoi timer_counter)
//   Gan theo TEN MODULE nen chay ca o TB khoi (tb_timer_counter) lan o TOP.
//   Cac assertion nay bao phu nhom loi M2..M8 cua mutation test; hai tinh huong
//   M6 (finish trung enable) va M7 (capture trung enable) khong tao duoc tu chan TOP,
//   nen co cover property rieng de chung minh TB khoi da di qua.
// =============================================================================

// -----------------------------------------------------------------------------
// controller - bang Finish_logic + bang Change (spec v5), SEL thang (v6)
// -----------------------------------------------------------------------------
module controller_sva (
    input logic       clk,
    input logic       rst_n,
    input logic [1:0] current_state,
    input logic       sel_tick,
    input logic       up_tick,
    input logic       down_tick,
    input logic       timeout_5s,
    input logic       finish,
    input logic       enable,
    input logic       update_en,
    input logic       changed
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);

    logic edit;
    logic state_sec;
    assign edit      = (current_state != 2'b00);
    assign state_sec = (current_state == 2'b11);

    a_ctl_known: assert property (!$isunknown({finish, enable, update_en, changed}))
        else $error("[SVA CTL] finish/enable/update_en/changed co X/Z");

    // Bang Finish_logic (v5)                                    -> mutation M4
    a_ctl_finish: assert property (finish == (timeout_5s | (state_sec & sel_tick)))
        else $error("[SVA CTL] finish sai bang Finish_logic");

    // enable = edit_mode & ~sel & (up ^ down): SEL thang (v6), UP+DOWN bi bo -> M2, M8
    a_ctl_enable: assert property (enable == (edit & ~sel_tick & (up_tick ^ down_tick)))
        else $error("[SVA CTL] enable sai (SEL phai thang, UP+DOWN khong chinh)");

    // update_en = finish & changed                               -> mutation M5
    a_ctl_update: assert property (update_en == (finish & changed))
        else $error("[SVA CTL] update_en != finish & changed");

    // Bang Change: finish -> 0 (uu tien); enable -> 1; con lai giu  -> mutation M3
    a_ctl_clear: assert property (finish |=> !changed)
        else $error("[SVA CTL] changed khong xoa sau finish");
    a_ctl_set: assert property (!finish && enable |=> changed)
        else $error("[SVA CTL] changed khong len 1 sau thao tac chinh");
    a_ctl_hold: assert property (!finish && !enable |=> $stable(changed))
        else $error("[SVA CTL] changed doi khi khong co finish/enable");

    c_ctl_commit:          cover property (update_en);
    c_ctl_finish_nochange: cover property (finish && !changed);
    c_ctl_finish_enable:   cover property (finish && enable);   // phim trung timeout (chi o TB khoi)
endmodule

// -----------------------------------------------------------------------------
// edit_value - uu tien capture > finish (giu) > enable (+-1, quay vong) > giu
// -----------------------------------------------------------------------------
module edit_value_sva (
    input logic       clk,
    input logic       rst_n,
    input logic [1:0] current_state,
    input logic       finish,
    input logic       enable,
    input logic       up_tick,
    input logic [4:0] bg_hour,
    input logic [5:0] bg_min,
    input logic [5:0] bg_sec,
    input logic [4:0] set_hour,
    input logic [5:0] set_min,
    input logic [5:0] set_sec,
    input logic       capture
);
    localparam logic [1:0] SET_HOUR = 2'b01;
    localparam logic [1:0] SET_MIN  = 2'b10;
    localparam logic [1:0] SET_SEC  = 2'b11;

    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);

    // gio: 23 -> 0 khi tang, 0 -> 23 khi giam; phut/giay: 59 <-> 0; khong nho sang truong khac
    function automatic logic [4:0] h_step(input logic [4:0] h, input logic up);
        if (up) return (h >= 5'd23) ? 5'd0  : h + 5'd1;
        else    return (h == 5'd0)  ? 5'd23 : h - 5'd1;
    endfunction
    function automatic logic [5:0] ms_step(input logic [5:0] v, input logic up);
        if (up) return (v >= 6'd59) ? 6'd0  : v + 6'd1;
        else    return (v == 6'd0)  ? 6'd59 : v - 6'd1;
    endfunction

    logic        edit;
    logic        edit_ok;      // co thao tac chinh hop le o chu ky nay
    logic [16:0] set_v;
    logic [16:0] bg_v;
    logic        out_of_reset; // 0 o chu ky dau sau nha reset ($past chua co nghia)
    assign edit    = (current_state != 2'b00);
    assign edit_ok = !capture && !finish && enable && edit;
    assign set_v   = {set_hour, set_min, set_sec};
    assign bg_v    = {bg_hour, bg_min, bg_sec};

    always @(posedge clk or negedge rst_n)
        if (!rst_n) out_of_reset <= 1'b0;
        else        out_of_reset <= 1'b1;

    a_edt_known: assert property (!$isunknown({capture, set_v}))
        else $error("[SVA EDT] capture/set_* co X/Z");

    // capture = chu ky dau tien cua phien chinh
    a_edt_capture_def: assert property (out_of_reset |-> (capture == (edit && !$past(edit))))
        else $error("[SVA EDT] capture khong dung chu ky dau phien");

    // capture uu tien cao nhat: chup BG ke ca khi co phim          -> mutation M7
    a_edt_capture: assert property (capture |=> set_v == $past(bg_v))
        else $error("[SVA EDT] capture khong chup dung BG (capture phai uu tien hon chinh)");

    // finish: giu nguyen gia tri o chu ky ket thuc phien           -> mutation M6
    a_edt_finish_hold: assert property (!capture && finish |=> $stable(set_v))
        else $error("[SVA EDT] set_* doi o chu ky finish");

    a_edt_idle_hold: assert property (!capture && !finish && !(enable && edit) |=> $stable(set_v))
        else $error("[SVA EDT] set_* doi khi khong co capture/thao tac");

    // +-1 dung truong dang chon, quay vong dung bien, truong khac giu  -> mutation M9
    a_edt_hour: assert property (edit_ok && current_state == SET_HOUR |=>
                                 set_hour == h_step($past(set_hour), $past(up_tick)) &&
                                 set_min == $past(set_min) && set_sec == $past(set_sec))
        else $error("[SVA EDT] chinh gio sai (bien 0/23)");
    a_edt_min: assert property (edit_ok && current_state == SET_MIN |=>
                                set_min == ms_step($past(set_min), $past(up_tick)) &&
                                set_hour == $past(set_hour) && set_sec == $past(set_sec))
        else $error("[SVA EDT] chinh phut sai (bien 0/59)");
    a_edt_sec: assert property (edit_ok && current_state == SET_SEC |=>
                                set_sec == ms_step($past(set_sec), $past(up_tick)) &&
                                set_hour == $past(set_hour) && set_min == $past(set_min))
        else $error("[SVA EDT] chinh giay sai (bien 0/59)");

    // Tinh huong uu tien chi tao duoc o TB khoi (muc 8.3 cua bao cao)
    c_edt_capture_with_enable: cover property (capture && enable);             // CTL-08, M7
    c_edt_finish_with_enable:  cover property (!capture && finish && enable);  // TMR-02, M6
    // Bien gia tri (M9): quay vong va sat bien, ca hai chieu, ca ba truong
    c_edt_h_23_0:  cover property (edit_ok && current_state == SET_HOUR &&  up_tick && set_hour == 5'd23);
    c_edt_h_22_23: cover property (edit_ok && current_state == SET_HOUR &&  up_tick && set_hour == 5'd22);
    c_edt_h_0_23:  cover property (edit_ok && current_state == SET_HOUR && !up_tick && set_hour == 5'd0);
    c_edt_h_1_0:   cover property (edit_ok && current_state == SET_HOUR && !up_tick && set_hour == 5'd1);
    c_edt_m_59_0:  cover property (edit_ok && current_state == SET_MIN  &&  up_tick && set_min  == 6'd59);
    c_edt_m_58_59: cover property (edit_ok && current_state == SET_MIN  &&  up_tick && set_min  == 6'd58);
    c_edt_m_0_59:  cover property (edit_ok && current_state == SET_MIN  && !up_tick && set_min  == 6'd0);
    c_edt_m_1_0:   cover property (edit_ok && current_state == SET_MIN  && !up_tick && set_min  == 6'd1);
    c_edt_s_59_0:  cover property (edit_ok && current_state == SET_SEC  &&  up_tick && set_sec  == 6'd59);
    c_edt_s_58_59: cover property (edit_ok && current_state == SET_SEC  &&  up_tick && set_sec  == 6'd58);
    c_edt_s_0_59:  cover property (edit_ok && current_state == SET_SEC  && !up_tick && set_sec  == 6'd0);
    c_edt_s_1_0:   cover property (edit_ok && current_state == SET_SEC  && !up_tick && set_sec  == 6'd1);
endmodule
