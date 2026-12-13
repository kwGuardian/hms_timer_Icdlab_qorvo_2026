`timescale 1ns/1ps
// =============================================================================
// tb_hms_spec - kiem thu TOP hms_timer theo Spec v6 (dua tren v5; Bang 2, muc 2.8)
//   Kich thich qua chan vat ly sel_in/up_in/down_in (co debounce that).
//   Mac dinh P_DIV_1KHZ=4, P_DIV_1HZ=1000: giu dung TI LE thoi gian thuc
//   (1 ms = 4 clk, 1 s = 4000 clk) -> debounce 10 ms, cua so 300 ms,
//   timeout 5-6 s duoc do bang so chu ky.
//
//   Ngoai cac case, TB co MONITOR chay suot mo phong (vai tro assertion):
//     A1  moi xung tick/su kien/timeout_5s/update_en rong dung 1 chu ky clk
//     A2  sau update_en, chu ky ke tiep current_state = NORMAL
//     A3  h_out 0..23, m_out/s_out 0..59, khong X/Z sau reset
//     A4  bang mux2_1 (Spec v5): NORMAL -> dau ra = bg_*; dang chinh -> dau ra = set_*
//     A5  xung phim khong bao gio trung tick_1hz (bat bien pha cua kien truc)
//     A6  chu ky tick_1hz luon = 1 s, ke ca khi co update_en (giu pha bo chia)
// =============================================================================
module tb_hms_spec;

    // 1. Parameters
    parameter P_CLK_HALF           = 500;
    parameter P_DIV_1KHZ           = 4;
    parameter P_DIV_1HZ            = 1000;
    parameter P_DEBOUNCE_COUNT     = 10;
    parameter P_DOUBLE_CLICK_COUNT = 300;

    localparam integer PL_MS   = P_DIV_1KHZ;             // so clk / 1 ms
    localparam integer PL_SEC  = P_DIV_1KHZ * P_DIV_1HZ; // so clk / 1 s
    localparam integer PL_HOLD = 20 * PL_MS;             // giu nut 20 ms
    localparam integer PL_GAP  = 30 * PL_MS;             // nha nut 30 ms
    localparam integer PL_SLACK = 8;                     // tre xu ly (clk)

    // 2. Stimulus / DUT
    reg        clk;
    reg        rst_n;
    reg        sel_in;
    reg        up_in;
    reg        down_in;
    wire [4:0] h_out;
    wire [5:0] m_out;
    wire [5:0] s_out;

    hms_timer #(
        .P_DIV_1KHZ           (P_DIV_1KHZ),
        .P_DIV_1HZ            (P_DIV_1HZ),
        .P_DEBOUNCE_COUNT     (P_DEBOUNCE_COUNT),
        .P_DOUBLE_CLICK_COUNT (P_DOUBLE_CLICK_COUNT)
    ) dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .sel_in  (sel_in),
        .up_in   (up_in),
        .down_in (down_in),
        .h_out   (h_out),
        .m_out   (m_out),
        .s_out   (s_out)
    );

    initial clk = 0;
    always #P_CLK_HALF clk = ~clk;

    // 3. Test statistics
    integer        test_case;
    reg [8*16-1:0] case_id;
    integer        checks;
    integer        errors;
    integer        errors_before_case;
    integer        checks_before_case;
    integer        passed_cases;
    integer        failed_cases;
    integer        pending_cases;

    // 4. Monitor (lay mau tai posedge = gia tri cua chu ky vua ket thuc)
    integer cyc;
    integer n_sel, n_up, n_down, n_dbl, n_upd, n_to;
    integer n_sel_up_same, n_sel_down_same;
    integer t_enter, t_exit, t_updown;
    integer mon_samples, cap_samples;
    integer v_width, v_upd_state, v_range, v_cap, v_phase;
    integer v_hz_period, n_hz, last_hz, n_upd_between;
    reg     p_k1, p_hz, p_sel, p_up, p_down, p_dbl, p_to, p_upd;
    reg [1:0] p_state;
    reg [16:0] cap_out, cap_bg;   // dau ra va bg tai chu ky capture gan nhat

    initial begin
        cyc = 0;
        n_sel = 0; n_up = 0; n_down = 0; n_dbl = 0; n_upd = 0; n_to = 0;
        n_sel_up_same = 0; n_sel_down_same = 0;
        t_enter = 0; t_exit = 0; t_updown = 0;
        mon_samples = 0; cap_samples = 0;
        v_width = 0; v_upd_state = 0; v_range = 0; v_cap = 0; v_phase = 0;
        v_hz_period = 0; n_hz = 0; last_hz = 0; n_upd_between = 0;
        p_k1 = 0; p_hz = 0; p_sel = 0; p_up = 0; p_down = 0; p_dbl = 0; p_to = 0; p_upd = 0;
        p_state = 0;
    end

    always @(posedge clk) begin
        if (rst_n !== 1'b1) begin
            p_k1 = 0; p_hz = 0; p_sel = 0; p_up = 0; p_down = 0; p_dbl = 0; p_to = 0; p_upd = 0;
            p_state = 0;
            last_hz = 0;
        end else begin
            cyc         = cyc + 1;
            // A6: chu ky tick_1hz luon = 1 s (update_en khong reset pha bo chia)
            if (dut.update_en && last_hz != 0)
                n_upd_between = n_upd_between + 1;
            if (dut.tick_1hz) begin
                n_hz = n_hz + 1;
                if (last_hz != 0 && (cyc - last_hz) != PL_SEC) begin
                    v_hz_period = v_hz_period + 1;
                    if (v_hz_period <= 5) $display("MONITOR A6 tick_1hz period %0d != %0d at t=%0t", cyc - last_hz, PL_SEC, $time);
                end
                last_hz = cyc;
            end
            mon_samples = mon_samples + 1;
            // dem su kien
            if (dut.sel_tick)        n_sel  = n_sel + 1;
            if (dut.up_tick)         n_up   = n_up + 1;
            if (dut.down_tick)       n_down = n_down + 1;
            if (dut.sel_double_tick) n_dbl  = n_dbl + 1;
            if (dut.update_en)       n_upd  = n_upd + 1;
            if (dut.timeout_5s && !p_to) n_to = n_to + 1;
            if (dut.sel_tick && dut.up_tick)   n_sel_up_same   = n_sel_up_same + 1;
            if (dut.sel_tick && dut.down_tick) n_sel_down_same = n_sel_down_same + 1;
            if (dut.up_tick && dut.down_tick)  t_updown = cyc;
            if (p_state == 2'b00 && dut.current_state != 2'b00) t_enter = cyc;
            if (p_state != 2'b00 && dut.current_state == 2'b00) t_exit  = cyc;
            // A1: do rong xung = 1 chu ky
            if ((dut.tick_1khz && p_k1 && P_DIV_1KHZ > 1) || (dut.tick_1hz && p_hz && P_DIV_1KHZ * P_DIV_1HZ > 1) ||
                (dut.sel_tick && p_sel) || (dut.up_tick && p_up) || (dut.down_tick && p_down) ||
                (dut.sel_double_tick && p_dbl) || (dut.timeout_5s && p_to) || (dut.update_en && p_upd)) begin
                v_width = v_width + 1;
                if (v_width <= 5) $display("MONITOR A1 pulse wider than 1 clk at t=%0t", $time);
            end
            // A2: update_en -> chu ky sau ve NORMAL
            if (p_upd && dut.current_state != 2'b00) begin
                v_upd_state = v_upd_state + 1;
                if (v_upd_state <= 5) $display("MONITOR A2 state!=NORMAL after update_en at t=%0t", $time);
            end
            // A3: mien gia tri va X/Z
            if ((^{h_out, m_out, s_out} === 1'bx) || h_out > 23 || m_out > 59 || s_out > 59) begin
                v_range = v_range + 1;
                if (v_range <= 5) $display("MONITOR A3 output out of range/X %0d:%0d:%0d at t=%0t", h_out, m_out, s_out, $time);
            end
            // A4: bang mux2_1 (v5) - NORMAL lay bg, dang chinh lay set (ke ca chu ky capture)
            if (p_state == 2'b00 && dut.current_state != 2'b00) begin
                cap_samples = cap_samples + 1;
                cap_out     = {h_out, m_out, s_out};
                cap_bg      = {dut.bg_hour, dut.bg_min, dut.bg_sec};
            end
            if ((dut.current_state == 2'b00) ? ({h_out, m_out, s_out} !== {dut.bg_hour, dut.bg_min, dut.bg_sec})
                                             : ({h_out, m_out, s_out} !== {dut.set_hour, dut.set_min, dut.set_sec})) begin
                v_cap = v_cap + 1;
                if (v_cap <= 5) $display("MONITOR A4 mux output %0d:%0d:%0d sai nguon (state=%0d) at t=%0t",
                                         h_out, m_out, s_out, dut.current_state, $time);
            end
            // A5: bat bien pha
            if ((dut.sel_tick || dut.up_tick || dut.down_tick) && dut.tick_1hz)
                v_phase = v_phase + 1;
            p_k1 = dut.tick_1khz; p_hz = dut.tick_1hz; p_sel = dut.sel_tick; p_up = dut.up_tick;
            p_down = dut.down_tick; p_dbl = dut.sel_double_tick; p_to = dut.timeout_5s; p_upd = dut.update_en;
            p_state = dut.current_state;
        end
    end

    // 5. Helper tasks
    task cycles;
        input integer n;
    begin
        repeat (n) @(posedge clk);
        #1;
    end
    endtask

    task do_reset;
    begin
        @(negedge clk);
        rst_n   = 0;
        sel_in  = 0;
        up_in   = 0;
        down_in = 0;
        cycles(5);
        @(negedge clk);
        rst_n = 1;
        cycles(5);
    end
    endtask

    // mask: [0]=SEL [1]=UP [2]=DOWN ; nhan dong thoi cac nut trong mask
    task press;
        input [2:0] mask;
    begin
        @(negedge clk);
        sel_in  = mask[0];
        up_in   = mask[1];
        down_in = mask[2];
        cycles(PL_HOLD);
        @(negedge clk);
        sel_in  = 0;
        up_in   = 0;
        down_in = 0;
        cycles(PL_GAP);
    end
    endtask

    task enter_edit;
    begin
        press(3'b001);
        press(3'b001);
        display_result("dut.current_state", dut.current_state, 1, "enter SET_HOUR by double click");
        check(dut.current_state === 2'b01, "enter SET_HOUR by double click");
    end
    endtask

    // Nhan SEL va dung ngay sau canh ket thuc phien (de kiem tra BG vua nap,
    // truoc khi co the gap nhip tick_1hz ke tiep). Goi release_all sau do.
    task press_sel_commit;
        integer g;
    begin
        @(negedge clk);
        sel_in = 1;
        g = 0;
        while (dut.current_state !== 2'b00 && g < PL_HOLD) begin
            @(posedge clk);
            g = g + 1;
        end
        #1;
    end
    endtask

    task release_all;
    begin
        cycles(PL_HOLD);
        @(negedge clk);
        sel_in  = 0;
        up_in   = 0;
        down_in = 0;
        cycles(PL_GAP);
    end
    endtask

    task wait_normal;
        input integer max_cycles;
        integer g;
    begin
        g = 0;
        while (dut.current_state !== 2'b00 && g < max_cycles) begin
            @(posedge clk);
            g = g + 1;
        end
        #1;
    end
    endtask

    // 6. Test cases
    integer n0, u0, d0;
    integer dur;
    integer guard;
    reg [4:0] h0;
    reg [5:0] m0, s0;

    // Spec 2.5: timeout 5-6 s khi khong thao tac; xung 1 clk
    task SYS_11;
    begin
        start_case(11, "SYS-11");
        do_reset;
        u0 = n_upd;
        enter_edit;
        wait_normal(8 * PL_SEC);
        dur = t_exit - t_enter;
        $display("INFO SYS-11 timeout duration = %0d clk = %0d ms (1 s = %0d clk)", dur, dur / PL_MS, PL_SEC);
        display_result("timeout duration >= 5 s", dur >= 5 * PL_SEC, 1, "SYS-11 timeout not earlier than 5 s");
        check(dur >= 5 * PL_SEC, "SYS-11 timeout not earlier than 5 s");
        display_result("timeout duration <= 6 s", dur <= 6 * PL_SEC + PL_SLACK, 1, "SYS-11 timeout not later than 6 s");
        check(dur <= 6 * PL_SEC + PL_SLACK, "SYS-11 timeout not later than 6 s");
        display_result("update_en pulses", n_upd - u0, 0, "SYS-11 no commit without edit");
        check(n_upd == u0, "SYS-11 no commit without edit");
        finish_case;
    end
    endtask

    // Spec v6 2.8: SEL dong thoi UP/DOWN -> chi chuyen truong/ket thuc, khong chinh
    task SYS_12;
    begin
        start_case(12, "SYS-12");
        do_reset;
        u0 = n_upd;
        n0 = n_sel_up_same;
        d0 = n_sel_down_same;
        enter_edit;
        h0 = dut.set_hour;
        m0 = dut.set_min;
        s0 = dut.set_sec;
        press(3'b011);  // SEL + UP tai SET_HOUR
        check(n_sel_up_same > n0, "SYS-12 SEL and UP ticks really coincided");
        display_result("dut.current_state", dut.current_state, 2, "SYS-12 SEL+UP at HOUR -> SET_MIN");
        check(dut.current_state === 2'b10, "SYS-12 SEL+UP at HOUR -> SET_MIN");
        display_result("dut.set_hour", dut.set_hour, h0, "SYS-12 hour not edited");
        check(dut.set_hour === h0, "SYS-12 hour not edited");
        display_result("changed", dut.u_timer_counter.u_controller.changed, 0, "SYS-12 changed stays 0");
        check(dut.u_timer_counter.u_controller.changed === 1'b0, "SYS-12 changed stays 0");
        press(3'b101);  // SEL + DOWN tai SET_MIN
        check(n_sel_down_same > d0, "SYS-12 SEL and DOWN ticks really coincided");
        display_result("dut.current_state", dut.current_state, 3, "SYS-12 SEL+DOWN at MIN -> SET_SEC");
        check(dut.current_state === 2'b11, "SYS-12 SEL+DOWN at MIN -> SET_SEC");
        display_result("dut.set_min", dut.set_min, m0, "SYS-12 minute not edited");
        check(dut.set_min === m0, "SYS-12 minute not edited");
        press(3'b011);  // SEL + UP tai SET_SEC -> ket thuc
        display_result("dut.current_state", dut.current_state, 0, "SYS-12 SEL+UP at SEC -> NORMAL");
        check(dut.current_state === 2'b00, "SYS-12 SEL+UP at SEC -> NORMAL");
        display_result("update_en pulses", n_upd - u0, 0, "SYS-12 nothing committed");
        check(n_upd == u0, "SYS-12 nothing committed");
        finish_case;
    end
    endtask

    // Spec v5 (bang mux2_1, Change) + v6 2.8: luu bang SEL co chinh; chu ky capture
    // phien sau hien thi SET cua phien truoc (mux chi xet trang thai)
    task SYS_13;
    begin
        start_case(13, "SYS-13");
        do_reset;
        cycles(PL_SEC + PL_SEC / 5);   // qua tick_1hz dau tien -> A6 do duoc chu ky chua lan nap
        u0 = n_upd;
        enter_edit;
        press(3'b010);              // UP gio 0 -> 1
        press(3'b001);              // -> SET_MIN
        press(3'b001);              // -> SET_SEC
        h0 = dut.set_hour;
        m0 = dut.set_min;
        s0 = dut.set_sec;
        press_sel_commit;           // SEL tai SET_SEC -> luu
        display_result("dut.current_state", dut.current_state, 0, "SYS-13 SEL at SEC ends session");
        check(dut.current_state === 2'b00, "SYS-13 SEL at SEC ends session");
        display_result("BG at commit", {dut.bg_hour, dut.bg_min, dut.bg_sec}, {h0, m0, s0}, "SYS-13 BG = SET at commit edge");
        check({dut.bg_hour, dut.bg_min, dut.bg_sec} === {h0, m0, s0} && h0 === 5'd1, "SYS-13 BG = SET at commit edge");
        release_all;
        display_result("update_en pulses", n_upd - u0, 1, "SYS-13 exactly one commit");
        check(n_upd - u0 == 1, "SYS-13 exactly one commit");
        // cho 2 s de bg khac snapshot cu, roi vao phien moi: A4 kiem tra chu ky capture
        cycles(2 * PL_SEC);
        n0 = v_cap;
        d0 = cap_samples;
        enter_edit;
        display_result("capture-cycle samples", cap_samples - d0, 1, "SYS-13 capture cycle observed");
        check(cap_samples - d0 == 1, "SYS-13 capture cycle observed");
        display_result("capture-cycle display", cap_out, {h0, m0, s0}, "SYS-13 capture cycle shows previous SET (v5)");
        check(cap_out === {h0, m0, s0} && cap_bg !== {h0, m0, s0}, "SYS-13 capture cycle shows previous SET (v5)");
        display_result("mux source violations", v_cap - n0, 0, "SYS-13 mux follows state (A4)");
        check(v_cap == n0, "SYS-13 mux follows state (A4)");
        finish_case;
    end
    endtask

    // Spec v6 2.8: vao roi thoat bang SEL khong chinh -> khong update_en, nen van chay
    task SYS_14;
    begin
        start_case(14, "SYS-14");
        do_reset;
        u0 = n_upd;
        enter_edit;
        press(3'b001);
        press(3'b001);
        press(3'b001);
        display_result("dut.current_state", dut.current_state, 0, "SYS-14 SEL x3 ends session");
        check(dut.current_state === 2'b00, "SYS-14 SEL x3 ends session");
        display_result("update_en pulses", n_upd - u0, 0, "SYS-14 no commit without edit");
        check(n_upd == u0, "SYS-14 no commit without edit");
        s0 = dut.bg_sec;
        guard = 0;
        while (dut.bg_sec === s0 && guard < PL_SEC + PL_SLACK) begin
            @(posedge clk);
            guard = guard + 1;
        end
        #1;
        display_result("dut.bg_sec", dut.bg_sec, (s0 + 1) % 60, "SYS-14 background keeps running");
        check(dut.bg_sec === (s0 + 1) % 60, "SYS-14 background keeps running");
        check({h_out, m_out, s_out} === {dut.bg_hour, dut.bg_min, dut.bg_sec}, "SYS-14 output = background");
        finish_case;
    end
    endtask

    // Bang 2: 23:59:59 -> 00:00:00 tai TOP (dat gio bang nut that)
    task SYS_15;
    begin
        start_case(15, "SYS-15");
        do_reset;
        enter_edit;
        press(3'b100);                     // gio 0 -> 23
        press(3'b001);                     // -> SET_MIN
        press(3'b100);                     // phut 0 -> 59
        press(3'b001);                     // -> SET_SEC
        guard = 0;
        while (dut.set_sec !== 6'd59 && guard < 70) begin
            press(3'b100);                 // giay giam vong ve 59
            guard = guard + 1;
        end
        press_sel_commit;                  // luu
        display_result("BG after commit", {dut.bg_hour, dut.bg_min, dut.bg_sec}, {5'd23, 6'd59, 6'd59}, "SYS-15 BG = 23:59:59");
        check({dut.bg_hour, dut.bg_min, dut.bg_sec} === {5'd23, 6'd59, 6'd59}, "SYS-15 BG = 23:59:59");
        guard = 0;
        while (dut.bg_sec === 6'd59 && guard < PL_SEC + PL_SLACK) begin
            @(posedge clk);
            guard = guard + 1;
        end
        #1;
        display_result("OUT after rollover", {h_out, m_out, s_out}, 0, "SYS-15 rollover to 00:00:00");
        check({h_out, m_out, s_out} === 17'd0, "SYS-15 rollover to 00:00:00");
        release_all;
        finish_case;
    end
    endtask

    // Double-Click: nhan 3 lan -> lan 3 chuyen SET_HOUR -> SET_MIN
    task SYS_16;
    begin
        start_case(16, "SYS-16");
        do_reset;
        n0 = n_dbl;
        press(3'b001);
        press(3'b001);
        press(3'b001);
        display_result("double pulses", n_dbl - n0, 1, "SYS-16 one double");
        check(n_dbl - n0 == 1, "SYS-16 one double");
        display_result("dut.current_state", dut.current_state, 2, "SYS-16 third click -> SET_MIN");
        check(dut.current_state === 2'b10, "SYS-16 third click -> SET_MIN");
        finish_case;
    end
    endtask

    // Double-Click: lan 2 sau cua so 300 ms khong vao cai dat, nhung mo cua so moi
    task SYS_17;
    begin
        start_case(17, "SYS-17");
        do_reset;
        press(3'b001);
        cycles(400 * PL_MS);
        press(3'b001);
        display_result("dut.current_state", dut.current_state, 0, "SYS-17 late second click ignored");
        check(dut.current_state === 2'b00, "SYS-17 late second click ignored");
        press(3'b001);
        display_result("dut.current_state", dut.current_state, 1, "SYS-17 late click opened new window");
        check(dut.current_state === 2'b01, "SYS-17 late click opened new window");
        finish_case;
    end
    endtask

    // Bang 8 / Debounce: giu SEL khi nha reset -> 1 sel_tick sau du thoi gian loc
    task SYS_18;
    begin
        start_case(18, "SYS-18");
        @(negedge clk);
        rst_n   = 0;
        sel_in  = 1;
        up_in   = 0;
        down_in = 0;
        cycles(5);
        n0 = n_sel;
        @(negedge clk);
        rst_n = 1;
        cycles(9 * PL_MS);
        display_result("sel_tick count @9ms", n_sel - n0, 0, "SYS-18 not accepted before 10 ms");
        check(n_sel == n0, "SYS-18 not accepted before 10 ms");
        cycles(16 * PL_MS);
        display_result("sel_tick count @25ms", n_sel - n0, 1, "SYS-18 accepted once after debounce");
        check(n_sel - n0 == 1, "SYS-18 accepted once after debounce");
        @(negedge clk);
        sel_in = 0;
        cycles(PL_GAP);
        check(n_sel - n0 == 1 && dut.current_state === 2'b00, "SYS-18 no extra event, stay NORMAL");
        finish_case;
    end
    endtask

    // Spec v6 2.7.2: UP+DOWN -> khong chinh, khong changed, nhung khoi dong lai timeout
    task SYS_19;
    begin
        start_case(19, "SYS-19");
        do_reset;
        u0 = n_upd;
        enter_edit;
        cycles(3 * PL_SEC);
        h0 = dut.set_hour;
        press(3'b110);
        display_result("dut.set_hour", dut.set_hour, h0, "SYS-19 UP+DOWN no edit");
        check(dut.set_hour === h0, "SYS-19 UP+DOWN no edit");
        check(dut.u_timer_counter.u_controller.changed === 1'b0, "SYS-19 UP+DOWN changed stays 0");
        check(dut.current_state === 2'b01, "SYS-19 still SET_HOUR after 3 s + UP+DOWN");
        wait_normal(8 * PL_SEC);
        dur = t_exit - t_updown;
        $display("INFO SYS-19 timeout after UP+DOWN = %0d clk = %0d ms", dur, dur / PL_MS);
        check(dur >= 5 * PL_SEC && dur <= 6 * PL_SEC + PL_SLACK, "SYS-19 timeout restarted by UP+DOWN (5-6 s)");
        check(n_upd == u0, "SYS-19 nothing committed");
        finish_case;
    end
    endtask

    // Tong hop monitor A1..A5 (assertion chay suot mo phong)
    task SYS_20;
    begin
        start_case(20, "SYS-20");
        $display("INFO SYS-20 monitored cycles=%0d capture cycles=%0d", mon_samples, cap_samples);
        display_result("A1 pulse width violations", v_width, 0, "SYS-20 A1 every pulse is 1 clk wide");
        check(v_width == 0, "SYS-20 A1 every pulse is 1 clk wide");
        display_result("A2 update_en->NORMAL violations", v_upd_state, 0, "SYS-20 A2 update_en then NORMAL");
        check(v_upd_state == 0, "SYS-20 A2 update_en then NORMAL");
        display_result("A3 range/X violations", v_range, 0, "SYS-20 A3 outputs in range, no X");
        check(v_range == 0, "SYS-20 A3 outputs in range, no X");
        display_result("A4 mux source violations", v_cap, 0, "SYS-20 A4 mux2_1 follows state (v5)");
        check(v_cap == 0, "SYS-20 A4 mux2_1 follows state (v5)");
        display_result("A5 key-tick vs tick_1hz coincidences", v_phase, 0, "SYS-20 A5 phase invariant");
        check(v_phase == 0, "SYS-20 A5 phase invariant");
        $display("INFO SYS-20 tick_1hz observed=%0d, update_en inside measured periods=%0d", n_hz, n_upd_between);
        display_result("A6 tick_1hz period violations", v_hz_period, 0, "SYS-20 A6 divider phase kept across update_en");
        check(v_hz_period == 0 && n_upd_between > 0, "SYS-20 A6 divider phase kept across update_en");
        finish_case;
    end
    endtask

    // 7. Main sequence
    initial begin
        checks        = 0;
        errors        = 0;
        passed_cases  = 0;
        failed_cases  = 0;
        pending_cases = 0;
        test_case     = 0;
        case_id       = "INIT";
        rst_n         = 0;
        sel_in        = 0;
        up_in         = 0;
        down_in       = 0;
        $display("INFO tb_hms_spec P_DIV_1KHZ=%0d P_DIV_1HZ=%0d (1 ms=%0d clk, 1 s=%0d clk)", P_DIV_1KHZ, P_DIV_1HZ, PL_MS, PL_SEC);
        SYS_11;
        SYS_12;
        SYS_13;
        SYS_14;
        SYS_15;
        SYS_16;
        SYS_17;
        SYS_18;
        SYS_19;
        SYS_20;
        report_summary;
        $finish;
    end

    initial begin
        #(80.0 * PL_SEC * 2.0 * P_CLK_HALF);
        $display("FAIL: simulation watchdog");
        report_summary;
        $finish;
    end

    // 8. Checks and reporting
    task start_case;
        input integer    number;
        input [8*16-1:0] id;
    begin
        test_case          = number;
        case_id            = id;
        errors_before_case = errors;
        checks_before_case = checks;
        $display("START %0s time=%0t", case_id, $time);
    end
    endtask

    task check;
        input             condition;
        input [8*240-1:0] message;
    begin
        checks = checks + 1;
        if (condition !== 1'b1) begin
            errors = errors + 1;
            $display("FAIL case=%0d %0s time=%0t: %0s", test_case, case_id, $time, message);
        end
    end
    endtask

    task finish_case;
    begin
        if (errors != errors_before_case) begin
            failed_cases = failed_cases + 1;
            $display("CASE_RESULT %0s FAIL checks=%0d errors=%0d", case_id, checks-checks_before_case, errors-errors_before_case);
        end else if (checks == checks_before_case) begin
            failed_cases = failed_cases + 1;
            errors       = errors + 1;
            $display("CASE_RESULT %0s FAIL: no checks executed", case_id);
        end else begin
            passed_cases = passed_cases + 1;
            $display("CASE_RESULT %0s PASS checks=%0d", case_id, checks-checks_before_case);
        end
    end
    endtask

    task display_result;
        input [8*160-1:0] signal_name;
        input [63:0]      actual;
        input [63:0]      expected;
        input [8*240-1:0] message;
    begin
        if (actual === expected)
            $display("OUTPUT %0s time=%0t signal=%0s expected=%0d actual=%0d PASS | %0s", case_id, $time, signal_name, expected, actual, message);
        else
            $display("OUTPUT %0s time=%0t signal=%0s expected=%0d actual=%0d FAIL | %0s", case_id, $time, signal_name, expected, actual, message);
    end
    endtask

    task report_summary;
    begin
        $display("CASES passed=%0d failed=%0d pending=%0d", passed_cases, failed_cases, pending_cases);
        $display("SUMMARY checks=%0d errors=%0d", checks, errors);
    end
    endtask

endmodule
