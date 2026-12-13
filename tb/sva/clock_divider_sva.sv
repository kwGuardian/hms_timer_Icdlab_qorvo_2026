// =============================================================================
// clock_divider_sva - checker SVA cho clock_divider (gan bang bind, xem hms_sva_bind.sv)
//   Viet theo SPEC, khong chep RTL:
//     * tick_1khz: dung 1 xung moi P_DIV_1KHZ chu ky clk (=> rong 1 clk khi P > 1)
//     * tick_1hz : dung 1 xung moi P_DIV_1KHZ*P_DIV_1HZ chu ky clk, trung tick_1khz
//   Tai TOP, A6 (chu ky tick_1hz = 1 s ke ca khi co update_en) duoc kiem o day vi
//   checker nay gan vao u_clock_divider ben trong hms_timer.
// =============================================================================
module clock_divider_sva #(
    parameter integer P_DIV_1KHZ = 1000,
    parameter integer P_DIV_1HZ  = 1000
)(
    input logic clk,
    input logic rst_n,
    input logic tick_1khz,
    input logic tick_1hz
);
    localparam integer PL_SEC = P_DIV_1KHZ * P_DIV_1HZ;

    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);

    // so chu ky ke tu xung gan nhat (0 = chua thay xung nao tu luc nha reset)
    integer n_k;
    integer n_h;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            n_k <= 0;
            n_h <= 0;
        end else begin
            n_k <= tick_1khz ? 1 : ((n_k != 0) ? n_k + 1 : 0);
            n_h <= tick_1hz  ? 1 : ((n_h != 0) ? n_h + 1 : 0);
        end
    end

    // Khong som (xung sau < P chu ky) va khong tre (cho qua P chu ky ma khong co xung)
    a_clk_1khz_period: assert property (n_k != 0 |-> (tick_1khz ? (n_k == P_DIV_1KHZ) : (n_k < P_DIV_1KHZ)))
        else $error("[SVA CLK] tick_1khz sai chu ky: %0d clk (mong doi %0d)", n_k, P_DIV_1KHZ);

    a_clk_1hz_period: assert property (n_h != 0 |-> (tick_1hz ? (n_h == PL_SEC) : (n_h < PL_SEC)))
        else $error("[SVA A6] tick_1hz sai chu ky: %0d clk (mong doi %0d)", n_h, PL_SEC);

    a_clk_1hz_aligned: assert property (tick_1hz |-> tick_1khz)
        else $error("[SVA CLK] tick_1hz khong trung tick_1khz");

    a_clk_known: assert property (!$isunknown({tick_1khz, tick_1hz}))
        else $error("[SVA CLK] tick_1khz/tick_1hz co X/Z");

    c_clk_1hz: cover property (tick_1hz && n_h == PL_SEC);
endmodule
