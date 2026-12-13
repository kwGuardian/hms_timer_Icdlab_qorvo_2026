// =============================================================================
// background_sva - checker SVA cho background_counter (dong ho nen 24 h)
//   Uu tien: reset > nap (update_en) > dem (tick_1hz) > giu.
//   Dem: giay +1; 59 -> 0 va nho sang phut; phut 59 -> 0 va nho sang gio; 23:59:59 -> 00:00:00.
// =============================================================================
module background_sva (
    input logic       clk,
    input logic       rst_n,
    input logic       tick_1hz,
    input logic       update_en,
    input logic [4:0] set_hour,
    input logic [5:0] set_min,
    input logic [5:0] set_sec,
    input logic [4:0] bg_hour,
    input logic [5:0] bg_min,
    input logic [5:0] bg_sec
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);

    function automatic logic [16:0] hms_inc(input logic [16:0] t);
        logic [4:0] h;
        logic [5:0] m;
        logic [5:0] s;
        {h, m, s} = t;
        if (s >= 6'd59) begin
            s = 6'd0;
            if (m >= 6'd59) begin
                m = 6'd0;
                h = (h >= 5'd23) ? 5'd0 : h + 5'd1;
            end else begin
                m = m + 6'd1;
            end
        end else begin
            s = s + 6'd1;
        end
        return {h, m, s};
    endfunction

    logic [16:0] bg_v;
    logic [16:0] set_v;
    assign bg_v  = {bg_hour, bg_min, bg_sec};
    assign set_v = {set_hour, set_min, set_sec};

    a_bg_known: assert property (!$isunknown(bg_v))
        else $error("[SVA BG] bg_* co X/Z");

    a_bg_load: assert property (update_en |=> bg_v == $past(set_v))
        else $error("[SVA BG] update_en khong nap dung SET (nap phai uu tien hon dem)");

    a_bg_count: assert property (!update_en && tick_1hz |=> bg_v == hms_inc($past(bg_v)))
        else $error("[SVA BG] dem/nho/quay vong sai");

    a_bg_hold: assert property (!update_en && !tick_1hz |=> $stable(bg_v))
        else $error("[SVA BG] bg_* doi khi khong co tick/nap");

    c_bg_load_on_tick: cover property (update_en && tick_1hz);                      // nap trung nhip
    c_bg_rollover:     cover property (!update_en && tick_1hz && bg_v == {5'd23, 6'd59, 6'd59});
endmodule
