// =============================================================================
// fsm_sva - checker SVA cho fsm (NORMAL / SET_HOUR / SET_MIN / SET_SEC)
//   Theo spec: NORMAL chi vao SET_HOUR bang nhan dup; trong che do chinh,
//   timeout_5s uu tien hon SEL va dua ve NORMAL; SEL chuyen truong HOUR->MIN->SEC->NORMAL;
//   nhan dup bi bo qua khi dang chinh; khong co su kien thi giu trang thai.
// =============================================================================
module fsm_sva (
    input logic       clk,
    input logic       rst_n,
    input logic       sel_tick,
    input logic       sel_double_tick,
    input logic       timeout_5s,
    input logic [1:0] current_state
);
    localparam logic [1:0] NORMAL   = 2'b00;
    localparam logic [1:0] SET_HOUR = 2'b01;
    localparam logic [1:0] SET_MIN  = 2'b10;
    localparam logic [1:0] SET_SEC  = 2'b11;

    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);

    logic edit;
    assign edit = (current_state != NORMAL);

    a_fsm_known: assert property (!$isunknown(current_state))
        else $error("[SVA FSM] current_state co X/Z");

    a_fsm_enter: assert property (current_state == NORMAL && sel_double_tick |=> current_state == SET_HOUR)
        else $error("[SVA FSM] NORMAL + nhan dup khong vao SET_HOUR");

    a_fsm_normal_stay: assert property (current_state == NORMAL && !sel_double_tick |=> current_state == NORMAL)
        else $error("[SVA FSM] roi NORMAL khi khong co nhan dup");

    a_fsm_timeout: assert property (edit && timeout_5s |=> current_state == NORMAL)
        else $error("[SVA FSM] timeout_5s khong dua ve NORMAL (timeout phai uu tien hon SEL)");

    a_fsm_hour_min: assert property (current_state == SET_HOUR && sel_tick && !timeout_5s |=> current_state == SET_MIN)
        else $error("[SVA FSM] SET_HOUR + SEL khong sang SET_MIN");

    a_fsm_min_sec: assert property (current_state == SET_MIN && sel_tick && !timeout_5s |=> current_state == SET_SEC)
        else $error("[SVA FSM] SET_MIN + SEL khong sang SET_SEC");

    a_fsm_sec_normal: assert property (current_state == SET_SEC && sel_tick |=> current_state == NORMAL)
        else $error("[SVA FSM] SET_SEC + SEL khong ve NORMAL");

    a_fsm_edit_stay: assert property (edit && !sel_tick && !timeout_5s |=> $stable(current_state))
        else $error("[SVA FSM] doi trang thai khi khong co SEL/timeout (nhan dup phai bi bo qua khi dang chinh)");

    // Tinh huong uu tien (phan lon chi tao duoc o TB khoi)
    c_fsm_sel_and_timeout: cover property (edit && sel_tick && timeout_5s);
    c_fsm_double_in_edit:  cover property (edit && sel_double_tick);
    c_fsm_sel_with_double: cover property (current_state == NORMAL && sel_tick && sel_double_tick);
endmodule
