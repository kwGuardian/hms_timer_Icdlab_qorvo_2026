`timescale 1ns/1ps
// =============================================================================
// hms_ref_model - MO HINH THAM CHIEU (golden model) cua hms_timer theo Spec v6 (dua tren v5)
//
// * Chi dung trong testbench, KHONG tong hop.
// * Viet theo bang/bieu thuc cua spec: moi canh clk tinh trang thai ke tiep tu
//   trang thai hien tai -> du doan h/m/s_out cho scoreboard so sanh tung chu ky.
// * Phat hien cac tinh huong chuc nang va bao cho bo coverage u_cov
//   (hms_func_cov.v) qua u_cov.hit(CV_*).  Id CV_* PHAI khop bang ten trong
//   hms_func_cov.v.
// =============================================================================
module hms_ref_model #(
    parameter P_CLK_HALF           = 500,
    parameter P_DIV_1KHZ           = 1000,
    parameter P_DIV_1HZ            = 1000,
    parameter P_DEBOUNCE_COUNT     = 10,
    parameter P_DOUBLE_CLICK_COUNT = 300,
    parameter P_COV_FILE           = "verify/testbench/sim/cov/func_cov.txt"
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       sel_in,
    input  wire       up_in,
    input  wire       down_in,

    output wire [4:0] exp_h,
    output wire [5:0] exp_m,
    output wire [5:0] exp_s,
    output wire [1:0] exp_state
);
    // ---------------- id coverage (khop hms_func_cov.v) ----------------
    localparam integer CV_RESET_ASSERT      = 0;
    localparam integer CV_RESET_IN_EDIT     = 1;
    localparam integer CV_RESET_WHILE_BTN   = 2;
    localparam integer CV_HELD_AT_RELEASE   = 3;
    localparam integer CV_SHORT_RESET       = 4;
    localparam integer CV_TICK_SEC          = 5;
    localparam integer CV_CARRY_SEC_MIN     = 6;
    localparam integer CV_CARRY_MIN_HOUR    = 7;
    localparam integer CV_ROLLOVER          = 8;
    localparam integer CV_PRESS_GLITCH      = 9;
    localparam integer CV_RELEASE_GLITCH    = 10;
    localparam integer CV_LONG_HOLD         = 11;
    localparam integer CV_SINGLE_EXPIRED    = 12;
    localparam integer CV_DOUBLE_FAST       = 13;
    localparam integer CV_DOUBLE_LATE       = 14;
    localparam integer CV_ARC_BASE          = 15;   // 15..25
    localparam integer CV_XKEY_BASE         = 26;   // 26..49 = 26 + state*6 + key
    localparam integer CV_EDIT_BASE         = 50;   // 50..55 hour up/down, min, sec
    localparam integer CV_WRAP_BASE         = 56;   // 56..61
    localparam integer CV_NEAR_MAX_BASE     = 62;   // 62..64
    localparam integer CV_KEY_RESTART_TO    = 65;
    localparam integer CV_CAPTURE_SHOWS_BG  = 66;
    localparam integer CV_COMMIT_UNDONE     = 67;
    localparam integer CV_COMMIT_SEL        = 68;
    localparam integer CV_COMMIT_TIMEOUT    = 69;
    localparam integer CV_EXIT_SEL_NOCHG    = 70;
    localparam integer CV_EXIT_TO_NOCHG     = 71;
    localparam integer CV_OUT_BASE          = 72;   // 72..80

    hms_func_cov #(.P_REPORT_FILE(P_COV_FILE)) u_cov ();

    // ---------------- trang thai mo hinh ----------------
    reg       r1, r2;                       // reset_sync
    integer   c1k, c1hz;                    // clock_divider
    reg       t1k, t1hz;
    reg [2:0] s1, s2, db, dbd, ev;          // bit0 SEL, bit1 UP, bit2 DOWN
    integer   dbc  [0:2];                   // bo dem debounce
    integer   hold [0:2];                   // do dai giu nut (coverage)
    reg       vf;                           // double-click: da co lan 1
    integer   dcnt;
    reg       dbl;                          // sel_double_tick
    reg [1:0] st;                           // FSM
    integer   tocnt;                        // timeout
    reg       fired, to;
    reg       emd, changed;                 // controller
    integer   bh, bm, bs;                   // thoi gian nen
    integer   eh, em, es;                   // thanh ghi chinh
    integer   ch, cm, cs;                   // ban chup (coverage)
    reg       in_reset;
    realtime  t_low;

    // ---------------- dau ra du doan (to hop) ----------------
    wire edit_mode = (st != 2'b00);
    wire capture   = edit_mode & ~emd;
    wire show_edit = edit_mode;                     // Spec v5: bang mux2_1 chi xet trang thai

    assign exp_state = st;
    assign exp_h     = show_edit ? eh[4:0] : bh[4:0];
    assign exp_m     = show_edit ? em[5:0] : bm[5:0];
    assign exp_s     = show_edit ? es[5:0] : bs[5:0];

    // ---------------- bien tam ----------------
    integer   k, key;
    integer   n_c1k, n_c1hz, n_dcnt, n_tocnt;
    integer   n_bh, n_bm, n_bs, n_eh, n_em, n_es;
    integer   n_dbc [0:2];
    reg       end1k, end1hz, n_t1hz, diff;
    reg [2:0] n_db, acc;
    reg       sel, up, dn, normal, expire, first, creset, n_vf, n_dbl;
    reg [1:0] n_st;
    reg       ten, cen, crst, expto, n_fired, n_to;
    reg       finish, een, upd, n_changed;

    task clear_all;
    begin
        c1k = 0; c1hz = 0; t1k = 0; t1hz = 0;
        s1 = 0; s2 = 0; db = 0; dbd = 0; ev = 0;
        for (k = 0; k < 3; k = k + 1) begin dbc[k] = 0; hold[k] = 0; end
        vf = 0; dcnt = 0; dbl = 0; st = 0;
        tocnt = 0; fired = 0; to = 0; emd = 0; changed = 0;
        bh = 0; bm = 0; bs = 0; eh = 0; em = 0; es = 0;
    end
    endtask

    initial begin
        r1 = 0; r2 = 0; in_reset = 0; t_low = 0;
        ch = 0; cm = 0; cs = 0;
        clear_all;
    end

    // xung reset ngan hon 1 chu ky clk
    always @(negedge rst_n) t_low = $realtime;
    always @(posedge rst_n) if ($realtime - t_low < 2.0 * P_CLK_HALF) u_cov.hit(CV_SHORT_RESET);

    // ---------------- cap nhat moi chu ky ----------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            if (!in_reset) begin
                u_cov.hit(CV_RESET_ASSERT);
                if (st != 2'b00) u_cov.hit(CV_RESET_IN_EDIT);
                if ((s1 | s2 | db) != 0 || dbc[0] || dbc[1] || dbc[2]) u_cov.hit(CV_RESET_WHILE_BTN);
            end
            in_reset = 1;
            r1 = 0;
            r2 = 0;
            clear_all;
        end else if (!r2) begin
            // reset_sync: cac khoi con van bi giu reset o canh nay
            in_reset = 0;
            if (r1 && {down_in, up_in, sel_in} != 3'b000) u_cov.hit(CV_HELD_AT_RELEASE);
            r2 = r1;
            r1 = 1'b1;
        end else begin
            in_reset = 0;

            // ===== gia tri dau ra cua chu ky nay (coverage gia tri) =====
            u_cov.hit(CV_OUT_BASE + 0 + ((exp_h == 0) ? 0 : (exp_h == 23) ? 2 : 1));
            u_cov.hit(CV_OUT_BASE + 3 + ((exp_m == 0) ? 0 : (exp_m == 59) ? 2 : 1));
            u_cov.hit(CV_OUT_BASE + 6 + ((exp_s == 0) ? 0 : (exp_s == 59) ? 2 : 1));

            // ===== clock_divider =====
            end1k  = (c1k == P_DIV_1KHZ - 1);
            n_c1k  = end1k ? 0 : c1k + 1;
            end1hz = (c1hz == P_DIV_1HZ - 1);
            n_c1hz = c1hz;
            n_t1hz = 1'b0;
            if (end1k) begin
                if (end1hz) begin n_c1hz = 0; n_t1hz = 1'b1; end
                else              n_c1hz = c1hz + 1;
            end

            // ===== nut bam: debounce (xac nhan sau P+1 tick) =====
            for (k = 0; k < 3; k = k + 1) begin
                diff   = s2[k] ^ db[k];
                acc[k] = diff & (dbc[k] == P_DEBOUNCE_COUNT) & t1k;
                if (!diff)    n_dbc[k] = 0;
                else if (t1k) n_dbc[k] = (dbc[k] == P_DEBOUNCE_COUNT) ? 0 : dbc[k] + 1;
                else          n_dbc[k] = dbc[k];
                n_db[k] = acc[k] ? s2[k] : db[k];
                if (!diff && dbc[k] > 0)
                    u_cov.hit(db[k] ? CV_RELEASE_GLITCH : CV_PRESS_GLITCH);
                if (db[k] && t1k) begin
                    hold[k] = hold[k] + 1;
                    if (hold[k] == 3 * P_DEBOUNCE_COUNT) u_cov.hit(CV_LONG_HOLD);
                end else if (!db[k]) begin
                    hold[k] = 0;
                end
            end

            // su kien cua chu ky hien tai (xung tu edge detector)
            sel = ev[0];
            up  = ev[1];
            dn  = ev[2];

            // trang thai x to hop phim
            case ({sel, up, dn})
                3'b100:  key = 0;   // SEL
                3'b010:  key = 1;   // UP
                3'b001:  key = 2;   // DOWN
                3'b011:  key = 3;   // UP+DOWN
                3'b110:  key = 4;   // SEL+UP
                3'b101:  key = 5;   // SEL+DOWN
                default: key = -1;
            endcase
            if (key >= 0) u_cov.hit(CV_XKEY_BASE + st * 6 + key);

            // ===== double-click (bang control) =====
            normal = (st == 2'b00);
            expire = vf & t1k & (dcnt == P_DOUBLE_CLICK_COUNT - 1);
            first  = normal & sel & ~vf;
            creset = ~normal | expire | (vf & sel);
            n_vf   = creset ? 1'b0 : (first ? 1'b1 : vf);
            n_dcnt = (creset | first) ? 0 : ((vf & t1k) ? dcnt + 1 : dcnt);
            n_dbl  = normal & sel & vf & ~expire;
            if (expire) u_cov.hit(CV_SINGLE_EXPIRED);
            if (n_dbl) begin
                if (3 * dcnt < 2 * P_DOUBLE_CLICK_COUNT)  u_cov.hit(CV_DOUBLE_FAST);
                if (4 * dcnt >= 3 * P_DOUBLE_CLICK_COUNT) u_cov.hit(CV_DOUBLE_LATE);
            end

            // ===== FSM (bang 2.6.2) =====
            if (st == 2'b00)  n_st = dbl ? 2'b01 : 2'b00;
            else if (to)      n_st = 2'b00;
            else if (sel)     n_st = (st == 2'b11) ? 2'b00 : st + 2'b01;
            else              n_st = st;
            case (st)
                2'b00: u_cov.hit(CV_ARC_BASE + ((n_st == 2'b00) ? 0 : 1));
                2'b01: u_cov.hit(CV_ARC_BASE + 2 + ((n_st == 2'b01) ? 0 : (n_st == 2'b10) ? 1 : 2));
                2'b10: u_cov.hit(CV_ARC_BASE + 5 + ((n_st == 2'b10) ? 0 : (n_st == 2'b11) ? 1 : 2));
                2'b11: u_cov.hit(CV_ARC_BASE + 8 + ((n_st == 2'b11) ? 0 : to ? 2 : 1));
            endcase

            // ===== timeout (5-6 s, xung 1 clk, khong lap, phim uu tien) =====
            ten   = (st != 2'b00);
            cen   = t1hz & ten & ~fired;
            crst  = ~ten | sel | up | dn;
            expto = cen & (tocnt >= 5);
            if (crst)        begin n_tocnt = 0;         n_fired = 1'b0;  end
            else if (expto)  begin n_tocnt = 0;         n_fired = 1'b1;  end
            else if (cen)    begin n_tocnt = tocnt + 1; n_fired = fired; end
            else             begin n_tocnt = tocnt;     n_fired = fired; end
            n_to = expto & ~crst;
            if (ten & (sel | up | dn) & (tocnt > 0)) u_cov.hit(CV_KEY_RESTART_TO);

            // ===== controller (Spec v5: Finish_logic + bang Change; v6: SEL thang) =====
            finish    = to | ((st == 2'b11) & sel);
            een       = ten & ~sel & (up ^ dn);
            upd       = finish & changed;
            n_changed = finish ? 1'b0 : (een ? 1'b1 : changed);
            if (upd & ~to)                 u_cov.hit(CV_COMMIT_SEL);
            if (upd & to)                  u_cov.hit(CV_COMMIT_TIMEOUT);
            if (finish & ~changed & ~to)   u_cov.hit(CV_EXIT_SEL_NOCHG);
            if (finish & ~changed & to)    u_cov.hit(CV_EXIT_TO_NOCHG);
            if (upd & (eh == ch) & (em == cm) & (es == cs))      u_cov.hit(CV_COMMIT_UNDONE);
            // chu ky capture ma SET cua phien truoc khac BG (dau ra hien SET cu 1 clk theo v5)
            if (capture & ((bh != eh) | (bm != em) | (bs != es))) u_cov.hit(CV_CAPTURE_SHOWS_BG);

            // ===== edit_value (Spec v5: capture > finish (giu) > enable) =====
            n_eh = eh; n_em = em; n_es = es;
            if (capture) begin
                n_eh = bh; n_em = bm; n_es = bs;
                ch   = bh; cm   = bm; cs   = bs;
            end else if (een & ~finish) begin
                case (st)
                    2'b01: if (up) begin
                               n_eh = (eh >= 23) ? 0 : eh + 1;
                               u_cov.hit(CV_EDIT_BASE + 0);
                               if (eh >= 23) u_cov.hit(CV_WRAP_BASE + 0);
                               if (eh == 22) u_cov.hit(CV_NEAR_MAX_BASE + 0);
                           end else begin
                               n_eh = (eh == 0) ? 23 : eh - 1;
                               u_cov.hit(CV_EDIT_BASE + 1);
                               if (eh == 0) u_cov.hit(CV_WRAP_BASE + 1);
                           end
                    2'b10: if (up) begin
                               n_em = (em >= 59) ? 0 : em + 1;
                               u_cov.hit(CV_EDIT_BASE + 2);
                               if (em >= 59) u_cov.hit(CV_WRAP_BASE + 2);
                               if (em == 58) u_cov.hit(CV_NEAR_MAX_BASE + 1);
                           end else begin
                               n_em = (em == 0) ? 59 : em - 1;
                               u_cov.hit(CV_EDIT_BASE + 3);
                               if (em == 0) u_cov.hit(CV_WRAP_BASE + 3);
                           end
                    2'b11: if (up) begin
                               n_es = (es >= 59) ? 0 : es + 1;
                               u_cov.hit(CV_EDIT_BASE + 4);
                               if (es >= 59) u_cov.hit(CV_WRAP_BASE + 4);
                               if (es == 58) u_cov.hit(CV_NEAR_MAX_BASE + 2);
                           end else begin
                               n_es = (es == 0) ? 59 : es - 1;
                               u_cov.hit(CV_EDIT_BASE + 5);
                               if (es == 0) u_cov.hit(CV_WRAP_BASE + 5);
                           end
                    default: ;
                endcase
            end

            // ===== background_counter (2.7.2) =====
            n_bh = bh; n_bm = bm; n_bs = bs;
            if (upd) begin
                n_bh = eh; n_bm = em; n_bs = es;
            end else if (t1hz) begin
                if (bs >= 59) begin
                    n_bs = 0;
                    if (bm >= 59) begin
                        n_bm = 0;
                        if (bh >= 23) begin n_bh = 0;      u_cov.hit(CV_ROLLOVER);       end
                        else          begin n_bh = bh + 1; u_cov.hit(CV_CARRY_MIN_HOUR); end
                    end else begin
                        n_bm = bm + 1;  u_cov.hit(CV_CARRY_SEC_MIN);
                    end
                end else begin
                    n_bs = bs + 1;      u_cov.hit(CV_TICK_SEC);
                end
            end

            // ===== ghi trang thai moi (dong thoi, nhu canh clk) =====
            c1k = n_c1k;  t1k = end1k;  c1hz = n_c1hz;  t1hz = n_t1hz;
            s2  = s1;     s1  = {down_in, up_in, sel_in};
            ev  = db & ~dbd;                  // edge detector: dung db, dbd CU
            dbd = db;
            db  = n_db;
            for (k = 0; k < 3; k = k + 1) dbc[k] = n_dbc[k];
            vf = n_vf;  dcnt = n_dcnt;  dbl = n_dbl;  st = n_st;
            tocnt = n_tocnt;  fired = n_fired;  to = n_to;
            emd = ten;  changed = n_changed;
            eh = n_eh;  em = n_em;  es = n_es;
            bh = n_bh;  bm = n_bm;  bs = n_bs;
        end
    end

endmodule
