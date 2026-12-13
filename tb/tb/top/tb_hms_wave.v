`timescale 1ns/1ps
// =============================================================================
// tb_hms_wave - TESTBENCH BLACK-BOX cho hms_timer (TOP) + xem waveform
//
// NGUYEN TAC: TB chi tac dong vao CHAN cua TOP
//     Kich thich : clk, rst_n, sel_in, up_in, down_in
//     Quan sat   : h_out, m_out, s_out
//   Khong doc / force bat ky tin hieu noi bo nao cua DUT.
//
// CACH KIEM TRA (3 lop):
//   1. Scoreboard  : hms_ref_model (mo hinh viet theo spec v6, dua tren v5) chay song song,
//                    so sanh h/m/s_out voi gia tri du doan o MOI chu ky clk.
//   2. Directed    : kiem gia tri tinh tay (vd 23:59:57 -> 00:00:00), doc lap
//                    voi mo hinh, va kiem hanh vi "dong bang" khi dang chinh.
//   3. Coverage    : 81 o functional coverage (verify/testbench/env/hms_func_cov.v), 10 nhom:
//                    reset, dem nen, nut, nhan dup, cung chuyen FSM, trang thai x phim,
//                    chinh/quay vong, dieu khien, thoat phien, gia tri dau ra.
//                    O nao = 0 -> HOLE -> TB bao FAIL. Bao cao: verify/testbench/sim/cov/func_cov_tb_hms_wave.txt
//
// File lien quan:  verify/testbench/env/hms_ref_model.v (mo hinh)  verify/testbench/env/hms_func_cov.v (coverage)
//
// Truong hop KHONG tao duoc tu chan TOP (da kiem o muc khoi - unit TB):
//   phim trung tick_1hz, lan nhan 2 trung moc het han double-click,
//   UP trong chu ky capture, timeout_5s khi da ve NORMAL
//   (xung phim luon lech pha +2 clk so voi tick_1khz).
//
// Tham so thu nho de xem wave: 1 tick_1khz = 4 clk, 1 s = 100 clk,
// debounce 3 tick, cua so nhan dup 20 tick.  Toan kich ban ~ 12.300 clk.
//
// Da kiem chung bang mutation test (cay 10 loi vao RTL): 8/10 bi bat; 2 con lai
// la loi khong the quan sat tu chan TOP (M6: phim trung tick het han) hoac
// tuong duong ve chuc nang (M12: changed van bi xoa o chu ky sau finish).
//
// Wave (chi gom tin hieu cap TB - dung tinh than black-box):
//   phase, exp_mode (ASCII) | clk, rst_n, sel_in, up_in, down_in
//   h_out, m_out, s_out | exp_h, exp_m, exp_s | mismatch   (Decimal)
// Chay (Xcelium):
//   bash code/verify/testbench/scripts/simulation.sh wave      -> code/verify/testbench/sim/waves/hms_wave.shm  (simvision)
//   neu bo -define SHM, TB ghi VCD chuan       -> code/verify/testbench/sim/waves/hms_wave.vcd
// =============================================================================
module tb_hms_wave;

    // ------------------------------------------------------------------ 1. Tham so
    // GLS (-define GLS): DUT la netlist sau tong hop -> khong con tham so, da co dinh
    // gia tri that luc tong hop (1000 x 1000, debounce 10, cua so nhan dup 300).
    // TB va mo hinh phai dung dung cac gia tri do.
    parameter P_CLK_HALF           = 500;
`ifdef GLS
    parameter P_DIV_1KHZ           = 1000;
    parameter P_DIV_1HZ            = 1000;
    parameter P_DEBOUNCE_COUNT     = 10;
    parameter P_DOUBLE_CLICK_COUNT = 300;
`else
    parameter P_DIV_1KHZ           = 4;
    parameter P_DIV_1HZ            = 25;
    parameter P_DEBOUNCE_COUNT     = 3;
    parameter P_DOUBLE_CLICK_COUNT = 20;
`endif

    localparam integer PL_MS   = P_DIV_1KHZ;              // clk / 1 tick_1khz
    localparam integer PL_SEC  = P_DIV_1KHZ * P_DIV_1HZ;  // clk / 1 s
    localparam integer PL_HOLD = P_DEBOUNCE_COUNT + 5;    // tick giu nut (> nguong debounce; = 8 khi debounce 3)
    localparam integer PL_GAP  = P_DEBOUNCE_COUNT + 5;    // tick nha nut
    localparam integer PL_LAT  = (P_DEBOUNCE_COUNT + 3) * PL_MS + 8; // tre xu ly nut (clk)

    localparam [2:0] SEL  = 3'b001;
    localparam [2:0] UP   = 3'b010;
    localparam [2:0] DOWN = 3'b100;

    // ------------------------------------------------------------------ 2. Chan TOP
    reg        clk;
    reg        rst_n;
    reg        sel_in;
    reg        up_in;
    reg        down_in;
    wire [4:0] h_out;
    wire [5:0] m_out;
    wire [5:0] s_out;

`ifdef GLS
    hms_timer dut (                       // netlist: khong co tham so
`else
    hms_timer #(
        .P_DIV_1KHZ           (P_DIV_1KHZ),
        .P_DIV_1HZ            (P_DIV_1HZ),
        .P_DEBOUNCE_COUNT     (P_DEBOUNCE_COUNT),
        .P_DOUBLE_CLICK_COUNT (P_DOUBLE_CLICK_COUNT)
    ) dut (
`endif
        .clk     (clk),
        .rst_n   (rst_n),
        .sel_in  (sel_in),
        .up_in   (up_in),
        .down_in (down_in),
        .h_out   (h_out),
        .m_out   (m_out),
        .s_out   (s_out)
    );

    initial clk = 1'b0;
    always #P_CLK_HALF clk = ~clk;

`ifdef GLS_SDF
    // gan delay that cua cell (SDF do Genus ghi ra), corner ss -> lay gia tri MAXIMUM
    initial $sdf_annotate("synthesis/outputs/delays.sdf", dut, , "verify/testbench/sim/gls/sdf_annotate.log", "MAXIMUM");
`endif

`ifdef GLS
 `define HMS_WAVE_COV "verify/testbench/sim/gls/func_cov_gls.txt"
`else
 `define HMS_WAVE_COV "verify/testbench/sim/cov/func_cov_tb_hms_wave.txt"
`endif

    // ------------------------------------------------------------------ 3. Mo hinh tham chieu
    wire [4:0] exp_h;
    wire [5:0] exp_m;
    wire [5:0] exp_s;
    wire [1:0] exp_state;

    hms_ref_model #(
        .P_CLK_HALF           (P_CLK_HALF),
        .P_DIV_1KHZ           (P_DIV_1KHZ),
        .P_DIV_1HZ            (P_DIV_1HZ),
        .P_DEBOUNCE_COUNT     (P_DEBOUNCE_COUNT),
        .P_DOUBLE_CLICK_COUNT (P_DOUBLE_CLICK_COUNT),
        .P_COV_FILE           (`HMS_WAVE_COV)
    ) u_ref (
        .clk       (clk),
        .rst_n     (rst_n),
        .sel_in    (sel_in),
        .up_in     (up_in),
        .down_in   (down_in),
        .exp_h     (exp_h),
        .exp_m     (exp_m),
        .exp_s     (exp_s),
        .exp_state (exp_state)
    );

    // ------------------------------------------------------------------ 4. Tin hieu xem wave
    reg [8*24-1:0] phase;
    reg [8*8-1:0]  exp_mode;
    reg            mismatch;

    always @(*) begin
        case (exp_state)
            2'b00:   exp_mode = "NORMAL";
            2'b01:   exp_mode = "SET_HOUR";
            2'b10:   exp_mode = "SET_MIN";
            default: exp_mode = "SET_SEC";
        endcase
    end

    initial begin
`ifdef SHM
        $shm_open("verify/testbench/sim/waves/hms_wave.shm");
        $shm_probe("A");                 // chi cap TB, khong vao ben trong DUT
`elsif GLS
        // GLS ~1e8 chu ky clk: khong ghi VCD (file se rat lon)
`else
        $dumpfile("verify/testbench/sim/waves/hms_wave.vcd");
        // chi ghi chan TOP + gia tri du doan + nhan giai doan (khong ghi bien phu cua TB)
        $dumpvars(0, phase, exp_mode, mismatch,
                     clk, rst_n, sel_in, up_in, down_in,
                     h_out, m_out, s_out, exp_h, exp_m, exp_s);
`endif
    end

    // ------------------------------------------------------------------ 5. Scoreboard moi chu ky
    integer cyc;
    integer n_cmp;
    integer n_mis;

    initial begin
        cyc      = 0;
        n_cmp    = 0;
        n_mis    = 0;
        mismatch = 1'b0;
    end

    always @(posedge clk) cyc = cyc + 1;

    always @(negedge clk) begin
        n_cmp = n_cmp + 1;
        if ({h_out, m_out, s_out} !== {exp_h, exp_m, exp_s}) begin
            mismatch = 1'b1;
            n_mis    = n_mis + 1;
            if (n_mis <= 10)
                $display("FAIL SCOREBOARD t=%0t phase=%0s DUT=%0d:%0d:%0d EXP=%0d:%0d:%0d",
                         $time, phase, h_out, m_out, s_out, exp_h, exp_m, exp_s);
        end else begin
            mismatch = 1'b0;
        end
    end

    // ------------------------------------------------------------------ 6. Tien ich thoi gian
    function integer tsec;                    // h:m:s -> so giay trong ngay
        input integer h, m, s;
        tsec = h * 3600 + m * 60 + s;
    endfunction

    function integer dsec;                    // a - b (mod 1 ngay)
        input integer a, b;
        dsec = (a - b + 86400) % 86400;
    endfunction

    function integer now_t;
        input dummy;
        now_t = tsec(h_out, m_out, s_out);
    endfunction

    // ------------------------------------------------------------------ 7. Task kich thich
    integer t_key;     // chu ky bat dau lan nhan phim gan nhat

    task cycles;
        input integer n;
    begin
        repeat (n) @(posedge clk);
        #1;
    end
    endtask

    task ticks;
        input integer n;
    begin
        cycles(n * PL_MS);
    end
    endtask

    task drive;
        input [2:0] mask;
    begin
        sel_in  = mask[0];
        up_in   = mask[1];
        down_in = mask[2];
    end
    endtask

    task press_t;                           // nhan sach, giu hold_t tick
        input [2:0]   mask;
        input integer hold_t;
    begin
        @(negedge clk);
        t_key = cyc;
        drive(mask);
        ticks(hold_t);
        @(negedge clk);
        drive(3'b000);
        ticks(PL_GAP);
    end
    endtask

    task press;
        input [2:0] mask;
    begin
        press_t(mask, PL_HOLD);
    end
    endtask

    task press_bounce;                      // rung khi nhan va khi nha
        input [2:0] mask;
    begin
        @(negedge clk); t_key = cyc; drive(mask); cycles(1);
        @(negedge clk); drive(3'b000); cycles(2);
        @(negedge clk); drive(mask);   cycles(1);
        @(negedge clk); drive(3'b000); cycles(1);
        @(negedge clk); drive(mask);   ticks(PL_HOLD);
        @(negedge clk); drive(3'b000); cycles(1);
        @(negedge clk); drive(mask);   cycles(2);
        @(negedge clk); drive(3'b000); ticks(PL_GAP);
    end
    endtask

    task press_short;                       // ngan hon nguong debounce
        input [2:0] mask;
    begin
        @(negedge clk); drive(mask);   ticks(1);
        @(negedge clk); drive(3'b000); ticks(PL_GAP);
    end
    endtask

    task press_release_glitch;              // dang giu thi nha rat ngan roi giu tiep
        input [2:0] mask;
    begin
        @(negedge clk); drive(mask);   ticks(PL_HOLD);
        @(negedge clk); drive(3'b000); ticks(1);
        @(negedge clk); drive(mask);   ticks(PL_HOLD);
        @(negedge clk); drive(3'b000); ticks(PL_GAP);
    end
    endtask

    task enter_edit;                        // nhan dup SEL (lan 2 o cuoi cua so)
    begin
        press(SEL);
        press(SEL);
    end
    endtask

    task press_tg;                          // nhan voi thoi gian giu / nha tuy chon (tick)
        input [2:0]   mask;
        input integer hold_t;
        input integer gap_t;
    begin
        @(negedge clk);
        t_key = cyc;
        drive(mask);
        ticks(hold_t);
        @(negedge clk);
        drive(3'b000);
        ticks(gap_t);
    end
    endtask

    task enter_edit_fast;                   // nhan dup nhanh (lan 2 o nua dau cua so)
    begin
        press_tg(SEL, P_DEBOUNCE_COUNT + 2, P_DEBOUNCE_COUNT + 2);
        press_tg(SEL, P_DEBOUNCE_COUNT + 2, PL_GAP);
    end
    endtask

    // dat truong dang chinh ve gia tri dich (chon chieu ngan nhat), quan sat qua h/m/s_out
    task set_field;
        input integer which;                // 0 = gio, 1 = phut, 2 = giay
        input integer target;
        integer cur, md, du, dd, g;
    begin
        md = (which == 0) ? 24 : 60;
        g  = 0;
        cur = (which == 0) ? h_out : (which == 1) ? m_out : s_out;
        while (cur != target && g < 70) begin
            du = (target - cur + md) % md;
            dd = (cur - target + md) % md;
            if (du <= dd) press(UP); else press(DOWN);
            cur = (which == 0) ? h_out : (which == 1) ? m_out : s_out;
            g = g + 1;
        end
    end
    endtask

    task wait_change;                       // cho den khi dau ra doi gia tri
        input integer max_clk;
        reg [16:0] v;
        integer g;
    begin
        v = {h_out, m_out, s_out};
        g = 0;
        while ({h_out, m_out, s_out} === v && g < max_clk) begin
            @(posedge clk);
            g = g + 1;
        end
        #1;
    end
    endtask

    task wait_sec_is;                       // cho den khi s_out = s
        input integer s;
        input integer max_clk;
        integer g;
    begin
        g = 0;
        while (s_out != s && g < max_clk) begin
            @(posedge clk);
            g = g + 1;
        end
        #1;
    end
    endtask

    // ------------------------------------------------------------------ 8. Kiem tra directed
    integer checks;
    integer errors;

    task check;
        input            cond;
        input [8*72-1:0] msg;
    begin
        checks = checks + 1;
        if (cond === 1'b1)
            $display("OUTPUT %0s t=%0t OUT=%0d:%0d:%0d PASS | %0s", phase, $time, h_out, m_out, s_out, msg);
        else begin
            errors = errors + 1;
            $display("FAIL %0s t=%0t OUT=%0d:%0d:%0d: %0s", phase, $time, h_out, m_out, s_out, msg);
        end
    end
    endtask

    task expect_out;
        input integer h, m, s;
        input [8*72-1:0] msg;
    begin
        check(h_out == h && m_out == m && s_out == s, msg);
    end
    endtask

    task expect_frozen;                     // dang chinh: dau ra dung yen du thoi gian troi
        input [8*72-1:0] msg;
        reg [16:0] v;
    begin
        v = {h_out, m_out, s_out};
        ticks(P_DIV_1HZ + 5);
        check({h_out, m_out, s_out} === v, msg);
    end
    endtask

    task expect_running;                    // NORMAL: dau ra tang theo giay
        input [8*72-1:0] msg;
        integer t0;
    begin
        t0 = now_t(0);
        cycles(PL_SEC + 2 * PL_MS);
        check(dsec(now_t(0), t0) >= 1, msg);
    end
    endtask

    // ------------------------------------------------------------------ 9. Kich ban
    integer snap_t, edit_t, dur, d, holes;

    initial begin
        checks = 0;
        errors = 0;
        t_key  = 0;
        rst_n  = 1'b0;
        drive(3'b000);

        // ===== R1: reset bat nguon; nha rst_n lech canh clk
        phase = "R1_POWER_ON_RESET";
        cycles(3);
        expect_out(0, 0, 0, "dang reset: 00:00:00");
        @(posedge clk); #300;
        rst_n = 1'b1;

        // ===== B1: dem nen
        phase = "B1_RUN";
        cycles(2 * PL_SEC + PL_SEC / 2);
        expect_out(0, 0, 2, "dem nen 2 s");

        // ===== K1/K5: UP, DOWN co rung o NORMAL -> khong tac dung
        phase = "K1_BOUNCE_UPDOWN_NORMAL";
        press_bounce(UP);
        press_bounce(DOWN);
        check(h_out == 0 && m_out == 0, "UP/DOWN o NORMAL khong doi gio/phut");
        expect_running("van chay o NORMAL");

        // ===== to hop phim o NORMAL: chi SEL duoc tinh cho nhan dup
        phase = "K_NORMAL_COMBOS";
        press(UP | DOWN);
        press(SEL | UP);
        ticks(P_DOUBLE_CLICK_COUNT);
        press(SEL | DOWN);
        ticks(P_DOUBLE_CLICK_COUNT);
        check(h_out == 0 && m_out == 0, "UP+DOWN, SEL+UP, SEL+DOWN o NORMAL khong doi gio/phut");
        expect_running("van NORMAL sau cac to hop phim");

        // ===== K2: nhan qua ngan -> bo qua
        phase = "K2_SHORT_PRESS";
        press_short(SEL);
        press_short(UP);
        press_short(DOWN);
        press_short(SEL);
        expect_running("nhan ngan bi loc, van NORMAL");

        // ===== K4: giu UP lau o NORMAL
        phase = "K4_LONG_HOLD";
        press_t(UP, 4 * P_DEBOUNCE_COUNT + 6);
        check(h_out == 0 && m_out == 0, "giu UP lau khong doi gio/phut");

        // ===== D1: nhan SEL don -> het cua so, khong vao chinh
        phase = "D_SINGLE_SEL";
        press(SEL);
        ticks(P_DOUBLE_CLICK_COUNT);
        expect_running("SEL don: khong vao che do chinh");

        // ===== K3: nha chua du lau roi nhan lai -> van 1 lan nhan
        phase = "K3_RELEASE_GLITCH";
        press_release_glitch(SEL);
        ticks(P_DOUBLE_CLICK_COUNT);
        expect_running("nha ngan giua chung khong thanh nhan dup");

        // ===== D2: lan 2 qua cua so (mo cua so moi), lan 3 nhanh -> vao chinh
        phase = "D_LATE_DOUBLE";
        press(SEL);
        ticks(P_DOUBLE_CLICK_COUNT + 6);
        press(SEL);
        press(SEL);
        expect_frozen("vao SET_HOUR: dau ra dung yen");

        // ===== E: chinh gio, quay vong, hoan tac
        phase = "E_HOUR";
        press(DOWN); expect_out(23, 0, s_out, "gio 0 -> 23 (quay vong)");
        press(UP);   check(h_out == 0,  "gio 23 -> 0 (quay vong)");
        press(UP);   check(h_out == 1,  "gio 0 -> 1");
        press(DOWN); check(h_out == 0,  "gio 1 -> 0");
        press(DOWN); check(h_out == 23, "gio 0 -> 23");
        press(DOWN); check(h_out == 22, "gio 23 -> 22");
        press(UP);   check(h_out == 23, "gio 22 -> 23 (sat bien, khong quay vong)");
        press(DOWN); check(h_out == 22, "gio 23 -> 22");

        phase = "E_UP+DOWN";
        press(UP | DOWN);
        check(h_out == 22, "UP+DOWN cung luc: khong doi");

        phase = "E_SEL+UP";
        press(SEL | UP);
        check(h_out == 22, "SEL+UP: chi sang SET_MIN, gio giu 22");

        phase = "E_MIN";
        press(DOWN); check(m_out == 59, "phut 0 -> 59 (quay vong)");
        press(UP);   check(m_out == 0,  "phut 59 -> 0 (quay vong)");
        press(DOWN); check(m_out == 59 && h_out == 22, "phut 0 -> 59, gio khong doi");
        press(DOWN); check(m_out == 58, "phut 59 -> 58");
        press(UP);   check(m_out == 59, "phut 58 -> 59 (sat bien, khong quay vong)");
        press(UP | DOWN); check(m_out == 59, "SET_MIN: UP+DOWN khong doi");

        phase = "E_SEL+DOWN";
        press(SEL | DOWN);
        check(m_out == 59, "SEL+DOWN: chi sang SET_SEC, phut giu 59");

        phase = "E_SEC";
        d = 0;
        while (s_out != 59 && d < 70) begin press(DOWN); d = d + 1; end
        check(s_out == 59, "giay giam vong qua 0 -> 59");
        press(UP);   check(s_out == 0,  "giay 59 -> 0 (quay vong)");
        press(DOWN); check(s_out == 59 && m_out == 59, "giay 0 -> 59, phut khong doi (khong muon)");
        press(DOWN); check(s_out == 58, "giay 59 -> 58");
        press(UP);   check(s_out == 59, "giay 58 -> 59 (sat bien, khong quay vong)");
        press(DOWN);
        press(DOWN);
        press(UP | DOWN);
        expect_out(22, 59, 57, "gia tri chinh = 22:59:57 (UP+DOWN o SET_SEC khong doi)");

        // ===== X1: SEL tai SET_SEC -> luu; nhip giay tiep -> nho sang phut va gio
        phase = "X1_COMMIT_SEL";
        press(SEL);
        wait_sec_is(0, 4 * PL_SEC);
        expect_out(23, 0, 0, "22:59:57 -> 23:00:00 (nho phut->gio)");

        // ===== D3: nhan 3 lan -> SET_MIN; chinh phut; luu; nho giay->phut
        phase = "D_TRIPLE_CLICK";
        press(SEL);
        press(SEL);
        press(SEL);
        press(UP);
        check(h_out == 23 && m_out == 1, "nhan 3 lan -> SET_MIN: UP doi phut 0 -> 1");
        press(SEL);
        set_field(2, 58);
        expect_out(23, 1, 58, "gia tri chinh = 23:01:58");
        phase = "X1_COMMIT_SEL_2";
        press(SEL);
        wait_sec_is(0, 3 * PL_SEC);
        expect_out(23, 2, 0, "23:01:59 -> 23:02:00 (nho giay->phut)");

        // ===== X4: vao chinh, khong thao tac -> timeout 5-6 s, khong nap
        phase = "X4_TIMEOUT_NO_CHANGE";
        enter_edit;
        snap_t = now_t(0);
        wait_change(8 * PL_SEC);
        dur = cyc - t_key;
        d   = dsec(now_t(0), snap_t);
        $display("INFO X4 thoat sau %0d clk tu lan nhan cuoi (1 s = %0d clk), dau ra nhay +%0d s", dur, PL_SEC, d);
        check(dur >= 5 * PL_SEC && dur <= 6 * PL_SEC + PL_LAT, "timeout trong 5-6 s");
        check(d >= 5 && d <= 7, "khong nap: dau ra = thoi gian nen dang chay");

        // ===== X5: phim UP+DOWN khoi dong lai timeout
        phase = "X5_TIMEOUT_RESTART";
        enter_edit;
        snap_t = now_t(0);
        cycles(3 * PL_SEC);
        press(UP | DOWN);
        cycles(3 * PL_SEC);
        check(now_t(0) == snap_t, "6+ s sau khi vao van dang chinh (timeout da khoi dong lai)");
        wait_change(8 * PL_SEC);
        dur = cyc - t_key;
        $display("INFO X5 thoat sau %0d clk tu lan nhan UP+DOWN", dur);
        check(dur >= 5 * PL_SEC && dur <= 6 * PL_SEC + PL_LAT, "timeout 5-6 s tinh tu UP+DOWN");
        check(dsec(now_t(0), snap_t) >= 8, "khong nap snapshot cu");

        // ===== X3: co chinh roi timeout -> nap
        phase = "X3_TIMEOUT_WITH_CHANGE";
        enter_edit;
        press(UP);
        edit_t = now_t(0);
        wait_change(8 * PL_SEC);
        dur = cyc - t_key;
        $display("INFO X3 dau ra doi lan dau sau %0d clk tu lan nhan cuoi", dur);
        check(now_t(0) == (edit_t + 1) % 86400, "timeout nap gia tri chinh, sau do +1 s");
        check(dur >= 5 * PL_SEC && dur <= 7 * PL_SEC + PL_LAT, "nap xay ra sau 5-6 s");

        // ===== X2: thoat bang SEL khong chinh -> khong nap
        phase = "X2_EXIT_SEL_NO_CHANGE";
        enter_edit;
        snap_t = now_t(0);
        cycles(2 * PL_SEC + PL_SEC / 2);    // du lau de phan biet "nap" (d~0) voi "khong nap" (d>=2)
        press(SEL | DOWN);                  // SET_HOUR -> SET_MIN, khong chinh
        press(SEL | UP);                    // SET_MIN  -> SET_SEC, khong chinh
        press(SEL | DOWN);                  // SET_SEC  -> NORMAL,  khong chinh
        d = dsec(now_t(0), snap_t);
        check(d >= 2 && d <= 5, "thoat: hien thoi gian nen dang chay, khong nap");

        // ===== X6/X7: timeout o SET_MIN va SET_SEC
        phase = "X6_TIMEOUT_IN_SET_MIN";
        enter_edit;
        snap_t = now_t(0);
        press(SEL);
        wait_change(8 * PL_SEC);
        dur = cyc - t_key;
        check(dur >= 5 * PL_SEC && dur <= 6 * PL_SEC + PL_LAT, "SET_MIN: timeout 5-6 s");
        check(dsec(now_t(0), snap_t) >= 5, "SET_MIN: timeout khong nap");

        phase = "X7_TIMEOUT_IN_SET_SEC";
        enter_edit;
        snap_t = now_t(0);
        press(SEL);
        press(SEL);
        wait_change(8 * PL_SEC);
        dur = cyc - t_key;
        check(dur >= 5 * PL_SEC && dur <= 6 * PL_SEC + PL_LAT, "SET_SEC: timeout 5-6 s");
        check(dsec(now_t(0), snap_t) >= 5, "SET_SEC: timeout khong nap");

        // ===== E6: chinh roi hoan tac -> van nap (co changed)
        phase = "E_UNDO_THEN_COMMIT";
        enter_edit;
        snap_t = now_t(0);
        press(UP);
        press(DOWN);
        check(now_t(0) == snap_t, "UP roi DOWN: tro ve gia tri chup");
        press(SEL);
        press(SEL);
        press(SEL);
        wait_change(2 * PL_SEC);
        // ~4.6 s trong phien: neu KHONG nap, dau ra phai >= chup + 4 s
        d = dsec(now_t(0), snap_t);
        check(d >= 1 && d <= 2, "da nap ban chup (dau ra = chup + 1..2 s, khong phai +4 s)");

        // ===== B4: 23:59:57 -> 00:00:00
        phase = "B4_ROLLOVER";
        enter_edit;
        set_field(0, 23);
        press(SEL);
        set_field(1, 59);
        press(SEL);
        set_field(2, 57);
        expect_out(23, 59, 57, "gia tri chinh = 23:59:57");
        press(SEL);
        wait_sec_is(0, 4 * PL_SEC);
        expect_out(0, 0, 0, "23:59:59 -> 00:00:00");

        // ===== R3: reset trong luc dang chinh
        phase = "R3_RESET_IN_EDIT";
        enter_edit_fast;
        expect_frozen("nhan dup nhanh -> vao SET_HOUR");
        press(UP);
        @(negedge clk); #200;
        rst_n = 1'b0;
        #1;
        expect_out(0, 0, 0, "reset bat dong bo: 00:00:00 ngay lap tuc");
        cycles(3);
        @(posedge clk); #300;
        rst_n = 1'b1;
        cycles(PL_SEC + PL_SEC / 2);
        expect_out(0, 0, 1, "sau reset: NORMAL, chay tu 00:00:00");

        // ===== R4/R5: reset khi dang nhan; giu SEL qua luc nha reset
        phase = "R5_HELD_AT_RESET_RELEASE";
        @(negedge clk);
        drive(SEL);
        ticks(2);
        #200;
        rst_n = 1'b0;
        cycles(3);
        @(posedge clk); #300;
        rst_n = 1'b1;
        ticks(PL_HOLD);
        @(negedge clk);
        drive(3'b000);
        ticks(P_DEBOUNCE_COUNT + 3);        // nha > nguong debounce (= 6 khi debounce 3)
        press(SEL);
        expect_frozen("SEL giu qua reset = 1 lan nhan -> lan nay thanh nhan dup");
        press(SEL);
        press(SEL);
        press(SEL | UP);                    // SET_SEC: SEL+UP -> ket thuc, khong chinh
        expect_running("thoat ve NORMAL");

        // ===== R6: xung reset ngan hon 1 chu ky
        phase = "R6_SHORT_RESET";
        cycles(PL_SEC);
        @(posedge clk); #200;
        rst_n = 1'b0;
        #1;
        expect_out(0, 0, 0, "xung reset 300 ns van reset ngay");
        #299;
        rst_n = 1'b1;
        cycles(PL_SEC + PL_SEC / 2);
        expect_out(0, 0, 1, "sau xung reset ngan: chay lai tu 00:00:00");

        // ===== Tong ket
        phase = "DONE";
        cycles(PL_SEC / 2);
        $display("INFO SCOREBOARD compares=%0d mismatches=%0d", n_cmp, n_mis);
        check(n_mis == 0, "scoreboard: DUT = mo hinh o moi chu ky");
        u_ref.u_cov.report(holes);
        check(holes == 0, "coverage: khong con o trong");
        $display("SUMMARY checks=%0d errors=%0d", checks, errors);
        $finish;
    end

    // watchdog
    initial begin
        #(200.0 * PL_SEC * 2.0 * P_CLK_HALF);
        $display("FAIL: simulation watchdog phase=%0s", phase);
        $display("SUMMARY checks=%0d errors=%0d", checks, errors + 1);
        $finish;
    end

endmodule
