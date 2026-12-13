// =============================================================================
// hms_sva_bind - gan cac checker SVA vao RTL bang bind (khong sua RTL).
//   Gan theo TEN MODULE: moi instance cua module dich, o bat ky TB nao, deu duoc
//   gan checker. Module dich khong co trong thiet ke thi bind khong tao gi.
//   .* noi cong checker voi tin hieu CUNG TEN trong module dich (ke ca tin hieu
//   noi bo: changed, capture, rst_sync_n, ...).
//
//   Can elaborate module nay lam top thu hai:
//     Questa : vopt <tb_top> hms_sva_bind -o opt
//     Xcelium: xrun ... -top <tb_top> -top hms_sva_bind
// =============================================================================
module hms_sva_bind;
    bind clock_divider      clock_divider_sva #(.P_DIV_1KHZ(P_DIV_1KHZ), .P_DIV_1HZ(P_DIV_1HZ)) u_sva (.*);
    bind fsm                fsm_sva            u_sva (.*);
    bind timeout_5s_counter timeout_5s_sva     u_sva (.*);
    bind controller         controller_sva     u_sva (.*);
    bind edit_value         edit_value_sva     u_sva (.*);
    bind background_counter background_sva     u_sva (.*);
    bind hms_timer          hms_timer_sva #(.P_DIV_1KHZ(P_DIV_1KHZ), .P_DIV_1HZ(P_DIV_1HZ)) u_sva (.*);
endmodule
