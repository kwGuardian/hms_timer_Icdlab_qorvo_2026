`timescale 1ns/1ps
// =============================================================================
// tb_hms_rand - TESTBENCH NGAU NHIEN CO RANG BUOC (constrained-random) cho TOP
//
// Muc dich: dong coverage (coverage closure). TB directed (tb_hms_wave) chu yeu
// cham moi tinh huong 1 lan; TB nay sinh chuoi thao tac nguoi dung NGAU NHIEN
// theo trong so, chay voi NHIEU SEED, roi GOP coverage cac lan chay.
//
// * Black-box: chi lai clk/rst_n/sel_in/up_in/down_in, chi doc h/m/s_out.
// * Scoreboard: so sanh voi hms_ref_model o MOI chu ky (giong tb_hms_wave).
// * Coverage : 81 bin cua hms_func_cov (in ra log dang "COVER ... hits=N").
// * Tham so chay (plusargs):
//     +SEED=<n>     hat giong ngau nhien (mac dinh 1)   -> lap lai duoc 100%
//     +N_OPS=<n>    so thao tac ngau nhien (mac dinh 300)
//     +WAVE         ghi waveform (SHM neu -define SHM, nguoc lai VCD)
// * Chay nhieu seed + gop coverage: bash verify/testbench/scripts/simulation.sh random <so_seed> <so_thao_tac>
//
// Trong so thao tac (moi buoc boc 1 so 0..99):
//   0-29  nhan 1 to hop phim ngau nhien (giu/nha ngau nhien, co the qua ngan)
//  30-41  nhan dup voi khoang cach ngau nhien (nhanh / cham / qua cua so)
//  42-49  nhan co rung
//  50-55  nhieu: nhan qua ngan / nha chop nhoang giua luc giu
//  56-65  "kéo ve bien": dang chinh -> dat truong ve 0/1/max-1/max; dang NORMAL -> vao chinh
//  66-79  cho ngan / trung binh
//  80-87  cho dai 5-8 s (gay timeout)
//  88-91  nhan SEL 3 lan
//  92-94  giu nut rat lau
//  95-96  macro "23:59:5x roi cho qua nua dem"
//  97-99  reset (thuong / xung ngan < 1 clk / reset khi dang giu nut)
// =============================================================================
module tb_hms_rand;

    parameter P_CLK_HALF           = 500;
    parameter P_DIV_1KHZ           = 4;
    parameter P_DIV_1HZ            = 25;
    parameter P_DEBOUNCE_COUNT     = 3;
    parameter P_DOUBLE_CLICK_COUNT = 20;

    localparam integer PL_MS  = P_DIV_1KHZ;
    localparam integer PL_SEC = P_DIV_1KHZ * P_DIV_1HZ;
    localparam integer PL_DB  = P_DEBOUNCE_COUNT;
    localparam integer PL_DC  = P_DOUBLE_CLICK_COUNT;

    // ------------------------------------------------------------------ DUT + mo hinh
    reg        clk;
    reg        rst_n;
    reg        sel_in;
    reg        up_in;
    reg        down_in;
    wire [4:0] h_out;
    wire [5:0] m_out;
    wire [5:0] s_out;
    wire [4:0] exp_h;
    wire [5:0] exp_m;
    wire [5:0] exp_s;
    wire [1:0] exp_state;

    hms_timer #(
        .P_DIV_1KHZ           (P_DIV_1KHZ),
        .P_DIV_1HZ            (P_DIV_1HZ),
        .P_DEBOUNCE_COUNT     (P_DEBOUNCE_COUNT),
        .P_DOUBLE_CLICK_COUNT (P_DOUBLE_CLICK_COUNT)
    ) dut (
        .clk (clk), .rst_n (rst_n), .sel_in (sel_in), .up_in (up_in), .down_in (down_in),
        .h_out (h_out), .m_out (m_out), .s_out (s_out)
    );

    hms_ref_model #(
        .P_CLK_HALF           (P_CLK_HALF),
        .P_DIV_1KHZ           (P_DIV_1KHZ),
        .P_DIV_1HZ            (P_DIV_1HZ),
        .P_DEBOUNCE_COUNT     (P_DEBOUNCE_COUNT),
        .P_DOUBLE_CLICK_COUNT (P_DOUBLE_CLICK_COUNT),
        .P_COV_FILE           ("verify/testbench/sim/cov/func_cov_tb_hms_rand.txt")
    ) u_ref (
        .clk (clk), .rst_n (rst_n), .sel_in (sel_in), .up_in (up_in), .down_in (down_in),
        .exp_h (exp_h), .exp_m (exp_m), .exp_s (exp_s), .exp_state (exp_state)
    );

    initial clk = 1'b0;
    always #P_CLK_HALF clk = ~clk;

    // ------------------------------------------------------------------ scoreboard
    integer n_cmp;
    integer n_mis;
    integer n_x;

    initial begin n_cmp = 0; n_mis = 0; n_x = 0; end

    always @(negedge clk) begin
        n_cmp = n_cmp + 1;
        if (^{h_out, m_out, s_out} === 1'bx) n_x = n_x + 1;
        if ({h_out, m_out, s_out} !== {exp_h, exp_m, exp_s}) begin
            n_mis = n_mis + 1;
            if (n_mis <= 10)
                $display("FAIL SCOREBOARD seed=%0d t=%0t DUT=%0d:%0d:%0d EXP=%0d:%0d:%0d",
                         seed_arg, $time, h_out, m_out, s_out, exp_h, exp_m, exp_s);
        end
    end

    // ------------------------------------------------------------------ ngau nhien
    integer seed;                           // trang thai bo sinh ngau nhien (thay doi sau moi lan goi)
    integer seed_arg;                       // seed goc tu +SEED (de in / tai hien)
    integer n_ops;
    integer op;
    integer r;
    integer k;
    integer cnt_act [0:11];

    function integer urand;                 // so nguyen ngau nhien trong [lo, hi]
        input integer lo, hi;
    begin
        urand = lo + (($random(seed) & 32'h7fff_ffff) % (hi - lo + 1));
    end
    endfunction

    function [2:0] rand_mask;               // to hop phim co trong so
        input dummy;
        integer x;
    begin
        x = urand(0, 99);
        if      (x < 25) rand_mask = 3'b001;   // SEL
        else if (x < 45) rand_mask = 3'b010;   // UP
        else if (x < 65) rand_mask = 3'b100;   // DOWN
        else if (x < 75) rand_mask = 3'b110;   // UP+DOWN
        else if (x < 85) rand_mask = 3'b011;   // SEL+UP
        else if (x < 95) rand_mask = 3'b101;   // SEL+DOWN
        else             rand_mask = 3'b111;   // ca ba
    end
    endfunction

    // ------------------------------------------------------------------ thao tac co ban
    task cycles;  input integer n; begin repeat (n) @(posedge clk); #1; end endtask
    task ticks;   input integer n; begin cycles(n * PL_MS); end endtask

    task drive;
        input [2:0] mask;
    begin
        sel_in = mask[0]; up_in = mask[1]; down_in = mask[2];
    end
    endtask

    task press;                             // giu hold_t tick, nha gap_t tick
        input [2:0]   mask;
        input integer hold_t;
        input integer gap_t;
    begin
        @(negedge clk); drive(mask);   ticks(hold_t);
        @(negedge clk); drive(3'b000); ticks(gap_t);
    end
    endtask

    task press_norm;                        // nhan "binh thuong" chac chan qua debounce
        input [2:0] mask;
    begin
        press(mask, PL_DB + 3, PL_DB + 3);
    end
    endtask

    task press_bounce;
        input [2:0] mask;
    begin
        @(negedge clk); drive(mask);   cycles(urand(1, 3));
        @(negedge clk); drive(3'b000); cycles(urand(1, 3));
        @(negedge clk); drive(mask);   cycles(urand(1, 3));
        @(negedge clk); drive(3'b000); cycles(urand(1, 2));
        @(negedge clk); drive(mask);   ticks(urand(PL_DB + 2, 3 * PL_DB + 6));
        @(negedge clk); drive(3'b000); cycles(urand(1, 3));
        @(negedge clk); drive(mask);   cycles(urand(1, 3));
        @(negedge clk); drive(3'b000); ticks(urand(PL_DB + 2, PL_DC));
    end
    endtask

    task enter_edit;                        // nhan dup chac chan
    begin
        press(3'b001, PL_DB + 3, PL_DB + 3);
        press(3'b001, PL_DB + 3, PL_DB + 3);
    end
    endtask

    // dat truong dang chinh ve gia tri dich (quan sat qua dau ra; chieu ngan nhat)
    task set_field;
        input integer target;
        integer cur, md, du, dd, g;
    begin
        g = 0;
        while (exp_state != 2'b00 && g < 40) begin
            md  = (exp_state == 2'b01) ? 24 : 60;
            cur = (exp_state == 2'b01) ? h_out : (exp_state == 2'b10) ? m_out : s_out;
            if (cur == target) g = 40;
            else begin
                du = (target - cur + md) % md;
                dd = (cur - target + md) % md;
                press_norm((du <= dd) ? 3'b010 : 3'b100);
                g = g + 1;
            end
        end
    end
    endtask

    task corner_edit;                       // keo truong hien tai ve bien
        integer md, sel;
    begin
        if (exp_state == 2'b00) begin
            enter_edit;
        end else begin
            md  = (exp_state == 2'b01) ? 23 : 59;
            sel = urand(0, 3);
            set_field((sel == 0) ? 0 : (sel == 1) ? 1 : (sel == 2) ? md - 1 : md);
            // 80%: buoc theo huong VUOT/CHAM bien (max-1 -> max, max -> 0, 1 -> 0, 0 -> max)
            // (chinh trong so sau khi phan tich coverage: WRAP/xx_TO_MAX hay bi bo sot)
            if (urand(0, 99) < 80) press_norm((sel >= 2) ? 3'b010 : 3'b100);
            else                   press_norm(urand(0, 1) ? 3'b010 : 3'b100);
        end
    end
    endtask

    task midnight_macro;                    // dat 23:59:5x, luu, cho qua 00:00:00
    begin
        if (exp_state == 2'b00) enter_edit;
        if (exp_state == 2'b01) begin set_field(23); press_norm(3'b001); end
        if (exp_state == 2'b10) begin set_field(59); press_norm(3'b001); end
        if (exp_state == 2'b11) begin set_field(urand(55, 59)); press_norm(3'b001); end
        cycles(urand(4, 7) * PL_SEC);
    end
    endtask

    task do_reset;
        integer kind;
    begin
        kind = urand(0, 2);
        if (kind == 0) begin                // reset thuong, pha ngau nhien
            @(negedge clk); #(urand(1, 900));
            rst_n = 1'b0; cycles(urand(1, 5));
            #(urand(1, 900)); rst_n = 1'b1;
        end else if (kind == 1) begin       // xung ngan hon 1 chu ky, khong chua canh clk
            @(posedge clk); #(urand(50, 300));
            rst_n = 1'b0; #(urand(50, 400));
            rst_n = 1'b1;
        end else begin                      // reset khi dang giu nut, nha reset van giu
            @(negedge clk); drive(rand_mask(0)); ticks(urand(1, PL_DB));
            rst_n = 1'b0; cycles(urand(2, 6));
            #(urand(1, 900)); rst_n = 1'b1;
            ticks(urand(PL_DB + 2, 3 * PL_DB));
            @(negedge clk); drive(3'b000);
        end
        ticks(urand(PL_DB + 2, PL_DC));
    end
    endtask

    // ------------------------------------------------------------------ chuong trinh chinh
    integer holes;

    initial begin
        if (!$value$plusargs("SEED=%d", seed_arg)) seed_arg = 1;
        if (!$value$plusargs("N_OPS=%d", n_ops))   n_ops    = 300;
        seed = seed_arg;
        $display("INFO tb_hms_rand SEED=%0d N_OPS=%0d (1 s = %0d clk)", seed_arg, n_ops, PL_SEC);
        if ($test$plusargs("WAVE")) begin
`ifdef SHM
            $shm_open("verify/testbench/sim/waves/hms_rand.shm"); $shm_probe("A");
`else
            $dumpfile("verify/testbench/sim/waves/hms_rand.vcd");
            $dumpvars(0, clk, rst_n, sel_in, up_in, down_in, h_out, m_out, s_out, exp_h, exp_m, exp_s);
`endif
        end
        for (k = 0; k < 12; k = k + 1) cnt_act[k] = 0;

        rst_n = 1'b0; drive(3'b000);
        cycles(3);
        @(posedge clk); #(urand(1, 900));
        rst_n = 1'b1;
        cycles(PL_SEC / 2);

        for (op = 0; op < n_ops; op = op + 1) begin
            r = urand(0, 99);
            if (r < 30) begin
                cnt_act[0] = cnt_act[0] + 1;
                if (urand(0, 9) == 0) press(rand_mask(0), urand(4 * PL_DB, 6 * PL_DB), urand(PL_DB + 2, PL_DC + 10));
                else                  press(rand_mask(0), urand(PL_DB + 1, 3 * PL_DB + 6), urand(PL_DB + 2, PL_DC + 10));
            end else if (r < 42) begin
                cnt_act[1] = cnt_act[1] + 1;
                press(3'b001, PL_DB + 3, urand(PL_DB + 2, PL_DC + 6));
                press(3'b001, PL_DB + 3, urand(PL_DB + 2, PL_DC));
            end else if (r < 50) begin
                cnt_act[2] = cnt_act[2] + 1;
                press_bounce(rand_mask(0));
            end else if (r < 56) begin
                cnt_act[3] = cnt_act[3] + 1;
                if (urand(0, 1)) press(rand_mask(0), urand(1, PL_DB - 1), urand(PL_DB + 2, PL_DC));
                else begin
                    k = rand_mask(0);
                    @(negedge clk); drive(k);      ticks(PL_DB + 4);
                    @(negedge clk); drive(3'b000); ticks(urand(1, PL_DB - 1));
                    @(negedge clk); drive(k);      ticks(PL_DB + 4);
                    @(negedge clk); drive(3'b000); ticks(PL_DB + 3);
                end
            end else if (r < 66) begin
                cnt_act[4] = cnt_act[4] + 1;
                corner_edit;
            end else if (r < 80) begin
                cnt_act[5] = cnt_act[5] + 1;
                ticks(urand(1, 2 * P_DIV_1HZ));
            end else if (r < 88) begin
                cnt_act[6] = cnt_act[6] + 1;
                cycles(urand(5 * PL_SEC, 8 * PL_SEC));
            end else if (r < 92) begin
                cnt_act[7] = cnt_act[7] + 1;
                press_norm(3'b001); press_norm(3'b001); press_norm(3'b001);
            end else if (r < 95) begin
                cnt_act[8] = cnt_act[8] + 1;
                press(rand_mask(0), urand(4 * PL_DB, 8 * PL_DB), PL_DB + 3);
            end else if (r < 97) begin
                cnt_act[9] = cnt_act[9] + 1;
                midnight_macro;
            end else begin
                cnt_act[10] = cnt_act[10] + 1;
                do_reset;
            end
        end
        cycles(PL_SEC);

        $display("INFO ACTIONS press=%0d double=%0d bounce=%0d glitch=%0d corner=%0d wait=%0d wait_long=%0d triple=%0d hold=%0d midnight=%0d reset=%0d",
                 cnt_act[0], cnt_act[1], cnt_act[2], cnt_act[3], cnt_act[4], cnt_act[5],
                 cnt_act[6], cnt_act[7], cnt_act[8], cnt_act[9], cnt_act[10]);
        $display("INFO SCOREBOARD seed=%0d compares=%0d mismatches=%0d x=%0d", seed_arg, n_cmp, n_mis, n_x);
        u_ref.u_cov.report(holes);
        $display("SUMMARY checks=%0d errors=%0d", n_cmp, n_mis + n_x);
        $finish;
    end

    initial begin
        #(1.0e12);
        $display("FAIL: simulation watchdog seed=%0d", seed_arg);
        $display("SUMMARY checks=%0d errors=%0d", n_cmp, n_mis + 1);
        $finish;
    end

endmodule
