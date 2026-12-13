`timescale 1ns/1ps
// =============================================================================
// hms_func_cov - BO THU THAP FUNCTIONAL COVERAGE cho hms_timer (muc TOP)
//
// * Duoc khoi tao BEN TRONG hms_ref_model; mo hinh goi u_cov.hit(<id>) moi khi
//   mot tinh huong chuc nang xay ra (id dinh nghia bang localparam CV_* trong
//   hms_ref_model.v - PHAI khop bang ten duoi day).
// * 81 o, chia 10 nhom:
//     RESET(5) BACKGROUND(4) BUTTON(3) DOUBLE_CLICK(3) FSM_ARC(11)
//     STATE_x_KEY(24) EDIT(15) CONTROL(3) EXIT(4) OUTPUT_VAL(9)
// * report(): in bang coverage ra log va ghi file P_REPORT_FILE;
//   tra ve so o trong (hole) de testbench quyet dinh PASS/FAIL.
// =============================================================================
module hms_func_cov #(
    parameter P_REPORT_FILE = "verify/testbench/sim/cov/func_cov.txt"
)();
    localparam integer PL_NB  = 81;
    localparam integer PL_NG  = 10;

    integer cnt [0:PL_NB-1];
    integer i;
    integer g;
    integer fd;
    integer g_tot [0:PL_NG-1];
    integer g_cov [0:PL_NG-1];

    initial begin
        for (i = 0; i < PL_NB; i = i + 1) cnt[i] = 0;
    end

    // ---------------------------------------------------------------- ghi nhan
    task hit;
        input integer id;
    begin
        if (id >= 0 && id < PL_NB)
            cnt[id] = cnt[id] + 1;
        else
            $display("COVER_ERROR id=%0d ngoai pham vi", id);
    end
    endtask

    // ---------------------------------------------------------------- nhom
    function integer gidx;
        input integer id;
    begin
        if      (id <= 4)  gidx = 0;
        else if (id <= 8)  gidx = 1;
        else if (id <= 11) gidx = 2;
        else if (id <= 14) gidx = 3;
        else if (id <= 25) gidx = 4;
        else if (id <= 49) gidx = 5;
        else if (id <= 64) gidx = 6;
        else if (id <= 67) gidx = 7;
        else if (id <= 71) gidx = 8;
        else               gidx = 9;
    end
    endfunction

    function [8*12-1:0] gname;
        input integer n;
    begin
        case (n)
            0: gname = "RESET";        1: gname = "BACKGROUND";
            2: gname = "BUTTON";       3: gname = "DOUBLE_CLICK";
            4: gname = "FSM_ARC";      5: gname = "STATE_x_KEY";
            6: gname = "EDIT";         7: gname = "CONTROL";
            8: gname = "EXIT";         default: gname = "OUTPUT_VAL";
        endcase
    end
    endfunction

    // ---------------------------------------------------------------- ten o
    function [8*28-1:0] bname;
        input integer id;
    begin
        case (id)
            // RESET
            0:  bname = "RESET_ASSERT";             1:  bname = "RESET_IN_EDIT";
            2:  bname = "RESET_WHILE_BUTTON";       3:  bname = "HELD_AT_RESET_RELEASE";
            4:  bname = "SHORT_RESET_PULSE";
            // BACKGROUND
            5:  bname = "TICK_SEC";                 6:  bname = "CARRY_SEC_TO_MIN";
            7:  bname = "CARRY_MIN_TO_HOUR";        8:  bname = "ROLLOVER_23:59:59";
            // BUTTON
            9:  bname = "PRESS_GLITCH_REJECTED";    10: bname = "RELEASE_GLITCH_REJECTED";
            11: bname = "LONG_HOLD";
            // DOUBLE_CLICK
            12: bname = "SINGLE_SEL_EXPIRED";       13: bname = "DOUBLE_FAST(<2/3 window)";
            14: bname = "DOUBLE_LATE(>=3/4 window)";
            // FSM_ARC
            15: bname = "NORMAL->NORMAL";           16: bname = "NORMAL->SET_HOUR";
            17: bname = "SET_HOUR->SET_HOUR";       18: bname = "SET_HOUR->SET_MIN";
            19: bname = "SET_HOUR->NORMAL(timeout)";20: bname = "SET_MIN->SET_MIN";
            21: bname = "SET_MIN->SET_SEC";         22: bname = "SET_MIN->NORMAL(timeout)";
            23: bname = "SET_SEC->SET_SEC";         24: bname = "SET_SEC->NORMAL(SEL)";
            25: bname = "SET_SEC->NORMAL(timeout)";
            // STATE x KEY  (26 + state*6 + key)
            26: bname = "NORMAL   x SEL";           27: bname = "NORMAL   x UP";
            28: bname = "NORMAL   x DOWN";          29: bname = "NORMAL   x UP+DOWN";
            30: bname = "NORMAL   x SEL+UP";        31: bname = "NORMAL   x SEL+DOWN";
            32: bname = "SET_HOUR x SEL";           33: bname = "SET_HOUR x UP";
            34: bname = "SET_HOUR x DOWN";          35: bname = "SET_HOUR x UP+DOWN";
            36: bname = "SET_HOUR x SEL+UP";        37: bname = "SET_HOUR x SEL+DOWN";
            38: bname = "SET_MIN  x SEL";           39: bname = "SET_MIN  x UP";
            40: bname = "SET_MIN  x DOWN";          41: bname = "SET_MIN  x UP+DOWN";
            42: bname = "SET_MIN  x SEL+UP";        43: bname = "SET_MIN  x SEL+DOWN";
            44: bname = "SET_SEC  x SEL";           45: bname = "SET_SEC  x UP";
            46: bname = "SET_SEC  x DOWN";          47: bname = "SET_SEC  x UP+DOWN";
            48: bname = "SET_SEC  x SEL+UP";        49: bname = "SET_SEC  x SEL+DOWN";
            // EDIT
            50: bname = "EDIT_HOUR_UP";             51: bname = "EDIT_HOUR_DOWN";
            52: bname = "EDIT_MIN_UP";              53: bname = "EDIT_MIN_DOWN";
            54: bname = "EDIT_SEC_UP";              55: bname = "EDIT_SEC_DOWN";
            56: bname = "WRAP_HOUR_23_TO_0";        57: bname = "WRAP_HOUR_0_TO_23";
            58: bname = "WRAP_MIN_59_TO_0";         59: bname = "WRAP_MIN_0_TO_59";
            60: bname = "WRAP_SEC_59_TO_0";         61: bname = "WRAP_SEC_0_TO_59";
            62: bname = "HOUR_22_TO_23";            63: bname = "MIN_58_TO_59";
            64: bname = "SEC_58_TO_59";
            // CONTROL
            65: bname = "KEY_RESTARTS_TIMEOUT";     66: bname = "CAPTURE_SHOWS_PREV_SET";
            67: bname = "COMMIT_UNDONE_VALUE";
            // EXIT
            68: bname = "COMMIT_BY_SEL";            69: bname = "COMMIT_BY_TIMEOUT";
            70: bname = "EXIT_SEL_NO_CHANGE";       71: bname = "EXIT_TIMEOUT_NO_CHANGE";
            // OUTPUT_VAL
            72: bname = "H_OUT=0";                  73: bname = "H_OUT=1..22";
            74: bname = "H_OUT=23";                 75: bname = "M_OUT=0";
            76: bname = "M_OUT=1..58";              77: bname = "M_OUT=59";
            78: bname = "S_OUT=0";                  79: bname = "S_OUT=1..58";
            80: bname = "S_OUT=59";
            default: bname = "?";
        endcase
    end
    endfunction

    // ---------------------------------------------------------------- bao cao
    task report;
        output integer holes;
    begin
        holes = 0;
        for (g = 0; g < PL_NG; g = g + 1) begin g_tot[g] = 0; g_cov[g] = 0; end
        fd = $fopen(P_REPORT_FILE, "w");
        if (fd == 0) $display("COVER_WARN khong mo duoc %0s (thu muc chua ton tai?)", P_REPORT_FILE);
        if (fd != 0) $fdisplay(fd, "FUNCTIONAL COVERAGE - hms_timer (TOP)\n%-12s %-28s %s", "GROUP", "BIN", "HITS");
        for (i = 0; i < PL_NB; i = i + 1) begin
            g = gidx(i);
            g_tot[g] = g_tot[g] + 1;
            if (cnt[i] > 0) g_cov[g] = g_cov[g] + 1;
            else            holes    = holes + 1;
            $display("COVER %-12s %-28s hits=%0d%0s", gname(g), bname(i), cnt[i], (cnt[i] == 0) ? "   <-- HOLE" : "");
            if (fd != 0)
                $fdisplay(fd, "%-12s %-28s %0d%0s", gname(g), bname(i), cnt[i], (cnt[i] == 0) ? "   <-- HOLE" : "");
        end
        for (g = 0; g < PL_NG; g = g + 1) begin
            $display("COVER_GROUP %-12s %0d/%0d", gname(g), g_cov[g], g_tot[g]);
            if (fd != 0) $fdisplay(fd, "GROUP %-12s %0d/%0d", gname(g), g_cov[g], g_tot[g]);
        end
        $display("COVER total=%0d covered=%0d holes=%0d (%0d%%)", PL_NB, PL_NB - holes, holes, (100 * (PL_NB - holes)) / PL_NB);
        if (fd != 0) begin
            $fdisplay(fd, "TOTAL %0d/%0d (%0d%%)", PL_NB - holes, PL_NB, (100 * (PL_NB - holes)) / PL_NB);
            $fclose(fd);
        end
    end
    endtask

endmodule
