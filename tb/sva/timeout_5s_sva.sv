// =============================================================================
// timeout_5s_sva - checker SVA cho timeout_5s_counter
//   Theo spec v5/v6:
//     * timeout_5s rong dung 1 chu ky clk, chi phat sau mot xung tick_1hz trong che do chinh
//     * thao tac phim (SEL/UP/DOWN, ke ca UP+DOWN) uu tien khoi dong lai, ke ca khi
//       trung xung tick het han; o NORMAL khong bao gio timeout
//     * khong phat lap trong cung phien cho toi khi co phim hoac ve NORMAL
//   Thoi gian cho 5-6 s kiem o TOP (hms_timer_sva, A7) vi can biet chu ky 1 s.
// =============================================================================
module timeout_5s_sva (
    input logic       clk,
    input logic       rst_n,
    input logic       tick_1hz,
    input logic [1:0] current_state,
    input logic       sel_tick,
    input logic       up_tick,
    input logic       down_tick,
    input logic       timeout_5s
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);

    logic key;
    logic edit;
    assign key  = sel_tick | up_tick | down_tick;
    assign edit = (current_state != 2'b00);

    a_to_known: assert property (!$isunknown(timeout_5s))
        else $error("[SVA TO] timeout_5s co X/Z");

    a_to_width: assert property (timeout_5s |=> !timeout_5s)
        else $error("[SVA A1] timeout_5s rong hon 1 clk");

    a_to_after_tick: assert property (timeout_5s |-> $past(tick_1hz) && $past(edit))
        else $error("[SVA TO] timeout_5s khong di sau mot tick_1hz trong che do chinh");

    a_to_key_wins: assert property ((key || !edit) |=> !timeout_5s)
        else $error("[SVA TO] phim / NORMAL khong chan timeout o chu ky sau (phim phai uu tien khoi dong lai)");

    a_to_no_repeat: assert property (timeout_5s && edit && !key |=> (!timeout_5s until_with (key || !edit)))
        else $error("[SVA TO] timeout_5s phat lap trong cung phien");

    c_to_fire:         cover property (timeout_5s);
    c_to_key_on_tick:  cover property (edit && tick_1hz && key);       // TO-06 / TO-11 (khong tao duoc o TOP)
    c_to_updown:       cover property (edit && up_tick && down_tick);  // TO-10
endmodule
