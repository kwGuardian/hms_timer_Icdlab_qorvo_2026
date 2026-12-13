`timescale 1ns/1ps
module tb_timer_counter;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;

    reg clk;
    reg rst_n;
    reg [1:0] current_state;
    reg up_tick;
    reg down_tick;
    reg sel_tick;
    reg timeout_5s;
    reg [4:0] bg_hour;
    reg [5:0] bg_min;
    reg [5:0] bg_sec;
    reg [4:0] mux_set_hour;
    reg [5:0] mux_set_min;
    reg [5:0] mux_set_sec;

    // 2. Test variables
    // 2.1. DUT outputs
    wire [4:0] edit_set_hour;
    wire [5:0] edit_set_min;
    wire [5:0] edit_set_sec;
    wire ctrl_update_en;
    wire ctrl_enable;
    wire ctrl_finish;
    wire edit_finish;
    wire edit_enable;
    wire [4:0] mux_h_out;
    wire [5:0] mux_m_out;
    wire [5:0] mux_s_out;
    wire [4:0] timer_set_hour;
    wire [5:0] timer_set_min;
    wire [5:0] timer_set_sec;
    wire timer_update_en;
    wire [4:0] timer_h_out;
    wire [5:0] timer_m_out;
    wire [5:0] timer_s_out;
    wire [4:0] timer_saved_h;
    wire [5:0] timer_saved_m;
    wire [5:0] timer_saved_s;

    // 2.2. Reference values
    reg [4:0] timer_old_h;
    reg [5:0] timer_old_m;
    reg [5:0] timer_old_s;

    // 2.3. Test control
    integer test_case;
    reg [8*16-1:0] case_id;
    integer edit_i;
    integer ctrl_i;
    integer mux_i;
    integer timer_i;

    // 2.4. Test statistics
    integer checks;
    integer errors;
    integer errors_before_case;
    integer checks_before_case;
    integer passed_cases;
    integer failed_cases;
    integer pending_cases;
    reg pending_case;

    // 3. DUT connections
    // Spec v5: edit_value tu tao capture (tin hieu reset) va nhan enable/finish
    // tu controller (tin hieu control). Controller phu nay co sel_tick =
    // timeout_5s = 0 -> finish = 0, tuong duong test edit_value doc lap.
    controller edit_ctl (
        .clk           (clk),
        .rst_n         (rst_n),
        .current_state (current_state),
        .sel_tick      (1'b0),
        .up_tick       (up_tick),
        .down_tick     (down_tick),
        .timeout_5s    (1'b0),
        .finish        (edit_finish),
        .enable        (edit_enable),
        .update_en     ()
    );

    edit_value edit_dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .current_state (current_state),
        .finish        (edit_finish),
        .enable        (edit_enable),
        .up_tick       (up_tick),
        .bg_hour       (bg_hour),
        .bg_min        (bg_min),
        .bg_sec        (bg_sec),
        .set_hour      (edit_set_hour),
        .set_min       (edit_set_min),
        .set_sec       (edit_set_sec)
    );

    controller ctrl_dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .current_state (current_state),
        .sel_tick      (sel_tick),
        .up_tick       (up_tick),
        .down_tick     (down_tick),
        .timeout_5s    (timeout_5s),
        .finish        (ctrl_finish),
        .enable        (ctrl_enable),
        .update_en     (ctrl_update_en)
    );

    mux2_1 mux_dut (
        .current_state (current_state),
        .bg_hour       (bg_hour),
        .bg_min        (bg_min),
        .bg_sec        (bg_sec),
        .set_hour      (mux_set_hour),
        .set_min       (mux_set_min),
        .set_sec       (mux_set_sec),
        .h_out         (mux_h_out),
        .m_out         (mux_m_out),
        .s_out         (mux_s_out)
    );

    timer_counter timer_dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .current_state (current_state),
        .sel_tick      (sel_tick),
        .up_tick       (up_tick),
        .down_tick     (down_tick),
        .timeout_5s    (timeout_5s),
        .bg_hour       (bg_hour),
        .bg_min        (bg_min),
        .bg_sec        (bg_sec),
        .set_hour      (timer_set_hour),
        .set_min       (timer_set_min),
        .set_sec       (timer_set_sec),
        .update_en     (timer_update_en),
        .h_out         (timer_h_out),
        .m_out         (timer_m_out),
        .s_out         (timer_s_out)
    );

    // Observe BG commit
    background_counter bg_dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1hz  (1'b0),
        .update_en (timer_update_en),
        .set_hour  (timer_set_hour),
        .set_min   (timer_set_min),
        .set_sec   (timer_set_sec),
        .bg_hour   (timer_saved_h),
        .bg_min    (timer_saved_m),
        .bg_sec    (timer_saved_s)
    );

    // 4. Test logic
    // 4.1. Clock and sequence
    initial
    begin
        clk=0;
    end

    always #P_CLK_HALF clk=~clk;

    initial
    begin
        checks          = 0;
        errors          = 0;
        passed_cases    = 0;
        failed_cases    = 0;
        pending_cases   = 0;
        test_case       = 0;
        rst_n           = 0;
        current_state   = 0;
        up_tick         = 0;
        down_tick       = 0;
        sel_tick        = 0;
        timeout_5s      = 0;
        bg_hour         = 12;
        bg_min          = 34;
        bg_sec          = 56;
        mux_set_hour    = 7;
        mux_set_min     = 8;
        mux_set_sec     = 9;
        EDT_01;
        EDT_02;
        EDT_03;
        EDT_04;
        EDT_05;
        EDT_06;
        EDT_07;
        EDT_08;
        EDT_09;
        EDT_10;
        EDT_11;
        CTL_01;
        CTL_02;
        CTL_03;
        CTL_04;
        CTL_05;
        CTL_06;
        MUX_01;
        MUX_02;
        TMR_01;
        TMR_02;
        EDT_12;
        CTL_07;
        CTL_08;
        CTL_09;
        MUX_03;
        TMR_03;
        TMR_04;
        test_case = 29;
        report_summary;
        $finish;
    end

    // 4.2. Clock tasks
    task step;
    begin
        @(posedge clk);
        #1;
    end
    endtask

    // 4.3. Test cases
    task EDT_01;
    begin
        test_case = 1;
        start_case;
        case_id="EDT-01";
        display_start("EDT-01");
        // Initial reset
        begin
            @(negedge clk);
            rst_n           = 0;
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = 12;
            bg_min          = 34;
            bg_sec = 56;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 0, "EDT-01 reset");
            display_result("edit_dut.set_min", edit_set_min, 0, "EDT-01 reset");
            display_result("edit_dut.set_sec", edit_set_sec, 0, "EDT-01 reset");
            check((edit_set_hour === (0)) && (edit_set_min === (0)) && (edit_set_sec === (0)), "EDT-01 reset");
        end
        finish_case;
    end
    endtask

    task EDT_02;
    begin
        test_case = 2;
        start_case;
        case_id="EDT-02";
        display_start("EDT-02");
        begin
            @(negedge clk);
            current_state=0;
            up_tick=0;
            down_tick=0;
            bg_hour=(12);
            bg_min=(34);
            bg_sec=(56);
            begin
                step;
            end
            @(negedge clk);
            current_state=1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-02 capture all fields");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-02 capture all fields");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-02 capture all fields");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-02 capture all fields");
        end
        finish_case;
    end
    endtask

    task EDT_03;
    begin
        test_case = 3;
        start_case;
        case_id="EDT-03";
        display_start("EDT-03");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = 12;
            bg_min          = 34;
            bg_sec          = 56;
            begin
                step;
            end
            @(negedge clk);
            current_state=1;
            begin
                step;
            end
            begin
                step;
            end
        end
        @(negedge clk);
        bg_hour=8;
        bg_min=9;
        bg_sec=10;
        current_state=2;
        repeat(3)
        begin
            step;
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-03 preserve snapshot at MIN");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-03 preserve snapshot at MIN");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-03 preserve snapshot at MIN");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-03 preserve snapshot at MIN");
        end
        @(negedge clk);
        current_state=3;
        repeat(3)
        begin
            step;
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-03 preserve snapshot at SEC");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-03 preserve snapshot at SEC");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-03 preserve snapshot at SEC");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-03 preserve snapshot at SEC");
        end
        finish_case;
    end
    endtask

    task EDT_04;
    begin
        test_case = 4;
        start_case;
        case_id="EDT-04";
        display_start("EDT-04");
        begin
            @(negedge clk);
            current_state=0;
            up_tick=0;
            down_tick=0;
            bg_hour=(12);
            bg_min=(34);
            bg_sec=(56);
            begin
                step;
            end
            @(negedge clk);
            current_state=1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (1);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick=0;
            down_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 13, "EDT-04 UP hour");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-04 UP hour");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-04 UP hour");
            check((edit_set_hour === (13)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-04 UP hour");
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (1);
            up_tick         = (0);
            down_tick       = (1);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 11, "EDT-04 DOWN hour");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-04 DOWN hour");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-04 DOWN hour");
            check((edit_set_hour === (11)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-04 DOWN hour");
        end
        finish_case;
    end
    endtask

    task EDT_05;
    begin
        test_case = 5;
        start_case;
        case_id="EDT-05";
        display_start("EDT-05");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (2);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-05 UP minute");
            display_result("edit_dut.set_min", edit_set_min, 35, "EDT-05 UP minute");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-05 UP minute");
            check((edit_set_hour === (12)) && (edit_set_min === (35)) && (edit_set_sec === (56)), "EDT-05 UP minute");
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (2);
            up_tick         = (0);
            down_tick       = (1);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-05 DOWN minute");
            display_result("edit_dut.set_min", edit_set_min, 33, "EDT-05 DOWN minute");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-05 DOWN minute");
            check((edit_set_hour === (12)) && (edit_set_min === (33)) && (edit_set_sec === (56)), "EDT-05 DOWN minute");
        end
        finish_case;
    end
    endtask

    task EDT_06;
    begin
        test_case = 6;
        start_case;
        case_id="EDT-06";
        display_start("EDT-06");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (3);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-06 UP second");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-06 UP second");
            display_result("edit_dut.set_sec", edit_set_sec, 57, "EDT-06 UP second");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (57)), "EDT-06 UP second");
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (3);
            up_tick         = (0);
            down_tick       = (1);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-06 DOWN second");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-06 DOWN second");
            display_result("edit_dut.set_sec", edit_set_sec, 55, "EDT-06 DOWN second");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (55)), "EDT-06 DOWN second");
        end
        finish_case;
    end
    endtask

    task EDT_07;
    begin
        test_case = 7;
        start_case;
        case_id="EDT-07";
        display_start("EDT-07");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (23);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (1);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 0, "EDT-07 hour 23 to 0");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-07 hour 23 to 0");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-07 hour 23 to 0");
            check((edit_set_hour === (0)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-07 hour 23 to 0");
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (0);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (1);
            up_tick         = (0);
            down_tick       = (1);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 23, "EDT-07 hour 0 to 23");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-07 hour 0 to 23");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-07 hour 0 to 23");
            check((edit_set_hour === (23)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-07 hour 0 to 23");
        end
        // Sat bien (bo sung sau mutation test M9: nguong quay vong sai 22 thay vi 23)
        edit_one(2'd1, 1'b1, 5'd22, 6'd34, 6'd56, 5'd23, 6'd34, 6'd56, "EDT-07 hour 22 to 23 (no early wrap)");
        edit_one(2'd1, 1'b0, 5'd1,  6'd34, 6'd56, 5'd0,  6'd34, 6'd56, "EDT-07 hour 1 to 0 (no early wrap)");
        finish_case;
    end
    endtask

    task EDT_08;
    begin
        test_case = 8;
        start_case;
        case_id="EDT-08";
        display_start("EDT-08");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (59);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (2);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-08 minute 59 to 0");
            display_result("edit_dut.set_min", edit_set_min, 0, "EDT-08 minute 59 to 0");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-08 minute 59 to 0");
            check((edit_set_hour === (12)) && (edit_set_min === (0)) && (edit_set_sec === (56)), "EDT-08 minute 59 to 0");
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (0);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (2);
            up_tick         = (0);
            down_tick       = (1);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-08 minute 0 to 59");
            display_result("edit_dut.set_min", edit_set_min, 59, "EDT-08 minute 0 to 59");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-08 minute 0 to 59");
            check((edit_set_hour === (12)) && (edit_set_min === (59)) && (edit_set_sec === (56)), "EDT-08 minute 0 to 59");
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (59);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (3);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-08 second 59 to 0");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-08 second 59 to 0");
            display_result("edit_dut.set_sec", edit_set_sec, 0, "EDT-08 second 59 to 0");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (0)), "EDT-08 second 59 to 0");
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (0);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (3);
            up_tick         = (0);
            down_tick       = (1);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-08 second 0 to 59");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-08 second 0 to 59");
            display_result("edit_dut.set_sec", edit_set_sec, 59, "EDT-08 second 0 to 59");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (59)), "EDT-08 second 0 to 59");
        end
        // Sat bien (bo sung sau mutation test M9): khong quay vong som o 58 / 1
        edit_one(2'd2, 1'b1, 5'd12, 6'd58, 6'd56, 5'd12, 6'd59, 6'd56, "EDT-08 minute 58 to 59 (no early wrap)");
        edit_one(2'd2, 1'b0, 5'd12, 6'd1,  6'd56, 5'd12, 6'd0,  6'd56, "EDT-08 minute 1 to 0 (no early wrap)");
        edit_one(2'd3, 1'b1, 5'd12, 6'd34, 6'd58, 5'd12, 6'd34, 6'd59, "EDT-08 second 58 to 59 (no early wrap)");
        edit_one(2'd3, 1'b0, 5'd12, 6'd34, 6'd1,  5'd12, 6'd34, 6'd0,  "EDT-08 second 1 to 0 (no early wrap)");
        finish_case;
    end
    endtask

    task EDT_09;
    begin
        test_case = 9;
        start_case;
        case_id="EDT-09";
        display_start("EDT-09");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        for(edit_i=1;edit_i<=3;edit_i=edit_i+1)
        begin
            begin
                @(negedge clk);
                current_state   = (edit_i);
                up_tick         = (1);
                down_tick       = (1);
                begin
                    step;
                end
                @(negedge clk);
                up_tick         = 0;
                down_tick       = 0;
                begin
                    step;
                end
            end
            begin
                display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-09 simultaneous buttons hold");
                display_result("edit_dut.set_min", edit_set_min, 34, "EDT-09 simultaneous buttons hold");
                display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-09 simultaneous buttons hold");
                check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-09 simultaneous buttons hold");
            end
        end
        finish_case;
    end
    endtask

    task EDT_10;
    begin
        test_case = 10;
        start_case;
        case_id="EDT-10";
        display_start("EDT-10");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (0);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = (0);
            up_tick         = (0);
            down_tick       = (1);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 12, "EDT-10 no edit in NORMAL");
            display_result("edit_dut.set_min", edit_set_min, 34, "EDT-10 no edit in NORMAL");
            display_result("edit_dut.set_sec", edit_set_sec, 56, "EDT-10 no edit in NORMAL");
            check((edit_set_hour === (12)) && (edit_set_min === (34)) && (edit_set_sec === (56)), "EDT-10 no edit in NORMAL");
        end
        finish_case;
    end
    endtask

    task EDT_11;
    begin
        test_case = 11;
        start_case;
        case_id="EDT-11";
        display_start("EDT-11");
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (12);
            bg_min          = (34);
            bg_sec          = (56);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state   = 0;
            up_tick         = 0;
            down_tick       = 0;
            bg_hour         = (7);
            bg_min          = (8);
            bg_sec          = (9);
            begin
                step;
            end
            @(negedge clk);
            current_state   = 1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            display_result("edit_dut.set_hour", edit_set_hour, 7, "EDT-11 new session capture");
            display_result("edit_dut.set_min", edit_set_min, 8, "EDT-11 new session capture");
            display_result("edit_dut.set_sec", edit_set_sec, 9, "EDT-11 new session capture");
            check((edit_set_hour === (7)) && (edit_set_min === (8)) && (edit_set_sec === (9)), "EDT-11 new session capture");
        end
        finish_case;
    end
    endtask

    task CTL_01;
    begin
        test_case = 12;
        start_case;
        case_id="CTL-01";
        display_start("CTL-01");
        // Initial reset
        begin
            @(negedge clk);
            rst_n = 0;
            current_state    = 0;
            sel_tick         = 0;
            up_tick          = 0;
            down_tick        = 0;
            timeout_5s       = 0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            current_state    = 0;
            sel_tick         = 0;
            up_tick          = 0;
            down_tick        = 0;
            timeout_5s       = 0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            current_state   = 1;
            // Spec v6 2.7.2: chu ky dau phien la capture (chup gia tri) -> thao tac dua vao sau capture
            step;
            @(negedge clk);
            up_tick         = (1);
            down_tick       = (0);
            begin
                step;
            end
            @(negedge clk);
            up_tick         = 0;
            down_tick       = 0;
            begin
                step;
            end
        end
        @(negedge clk);
        rst_n=0;
        #1;
        begin
            display_result("ctrl_dut.changed", ctrl_dut.changed, 0, "CTL-01 reset");
            display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL-01 reset");
            check(ctrl_dut.changed === 0 && ctrl_update_en === 0, "CTL-01 reset");
        end
        finish_case;
    end
    endtask

    task CTL_02;
    begin
        test_case = 13;
        start_case;
        case_id="CTL-02";
        display_start("CTL-02");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            sel_tick=0;
            up_tick=0;
            down_tick=0;
            timeout_5s=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        @(negedge clk);
        current_state=3;
        sel_tick=1;
        #1;
        begin
            display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL-02 no change no save");
            check(ctrl_update_en === 0, "CTL-02 no change no save");
        end
        begin
            step;
        end
        begin
            display_result("ctrl_dut.changed", ctrl_dut.changed, 0, "CTL-02 unchanged flag");
            check(ctrl_dut.changed === 0, "CTL-02 unchanged flag");
        end
        finish_case;
    end
    endtask

    task CTL_03;
    begin
        test_case = 14;
        start_case;
        case_id="CTL-03";
        display_start("CTL-03");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            sel_tick=0;
            up_tick=0;
            down_tick=0;
            timeout_5s=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        for(ctrl_i=0;ctrl_i<2;ctrl_i=ctrl_i+1)
        begin
            begin
                @(negedge clk);
                rst_n = 0;
                current_state=0;
                sel_tick=0;
                up_tick=0;
                down_tick=0;
                timeout_5s=0;
                begin
                    step;
                end
                @(negedge clk);
                rst_n = 1;
            end
            begin
                @(negedge clk);
                current_state=1;
                // Spec v6 2.7.2: chu ky dau phien la capture (chup gia tri) -> thao tac dua vao sau capture
                step;
                @(negedge clk);
                up_tick=(ctrl_i==0);
                down_tick=(ctrl_i==1);
                begin
                    step;
                end
                @(negedge clk);
                up_tick=0;
                down_tick=0;
                begin
                    step;
                end
            end
            begin
                display_result("ctrl_dut.changed", ctrl_dut.changed, 1, "CTL-03 remember UP or DOWN");
                display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL-03 remember UP or DOWN");
                check(ctrl_dut.changed === 1 && ctrl_update_en === 0, "CTL-03 remember UP or DOWN");
            end
            @(negedge clk);
            current_state=2;
            begin
                step;
            end
            @(negedge clk);
            current_state=3;
            begin
                step;
            end
            begin
                display_result("ctrl_dut.changed", ctrl_dut.changed, 1, "CTL-03 retain across fields");
                display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL-03 retain across fields");
                check(ctrl_dut.changed === 1 && ctrl_update_en === 0, "CTL-03 retain across fields");
            end
        end
        finish_case;
    end
    endtask

    task CTL_04;
    begin
        test_case = 15;
        start_case;
        case_id="CTL-04";
        display_start("CTL-04");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            sel_tick=0;
            up_tick=0;
            down_tick=0;
            timeout_5s=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            current_state=1;
            // Spec v6 2.7.2: chu ky dau phien la capture (chup gia tri) -> thao tac dua vao sau capture
            step;
            @(negedge clk);
            up_tick=(1);
            down_tick=(1);
            begin
                step;
            end
            @(negedge clk);
            up_tick=0;
            down_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("ctrl_dut.changed", ctrl_dut.changed, 0, "CTL-04 XOR rejects both");
            display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL-04 XOR rejects both");
            check(ctrl_dut.changed === 0 && ctrl_update_en === 0, "CTL-04 XOR rejects both");
        end
        finish_case;
    end
    endtask

    task CTL_05;
    begin
        test_case = 16;
        start_case;
        case_id="CTL-05";
        display_start("CTL-05");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            sel_tick=0;
            up_tick=0;
            down_tick=0;
            timeout_5s=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            current_state=1;
            // Spec v6 2.7.2: chu ky dau phien la capture (chup gia tri) -> thao tac dua vao sau capture
            step;
            @(negedge clk);
            up_tick=(1);
            down_tick=(0);
            begin
                step;
            end
            @(negedge clk);
            up_tick=0;
            down_tick=0;
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state=3;
            timeout_5s=(0);
            sel_tick=!(0);
            #1;
            // Commit at next edge
            begin
                display_result("ctrl_dut.update_en", ctrl_update_en, 1, "CTL finish update BEFORE consuming edge");
                check(ctrl_update_en === 1, "CTL finish update BEFORE consuming edge");
            end
            begin
                step;
            end
            begin
                display_result("ctrl_dut.changed", ctrl_dut.changed, 0, "CTL clear changed AFTER finish edge");
                display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL clear changed AFTER finish edge");
                check(ctrl_dut.changed === 0 && ctrl_update_en === 0, "CTL clear changed AFTER finish edge");
            end
        end
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            sel_tick=0;
            up_tick=0;
            down_tick=0;
            timeout_5s=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            current_state=1;
            // Spec v6 2.7.2: chu ky dau phien la capture (chup gia tri) -> thao tac dua vao sau capture
            step;
            @(negedge clk);
            up_tick=(0);
            down_tick=(1);
            begin
                step;
            end
            @(negedge clk);
            up_tick=0;
            down_tick=0;
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state=3;
            timeout_5s=(1);
            sel_tick=!(1);
            #1;
            // Commit at next edge
            begin
                display_result("ctrl_dut.update_en", ctrl_update_en, 1, "CTL finish update BEFORE consuming edge");
                check(ctrl_update_en === 1, "CTL finish update BEFORE consuming edge");
            end
            begin
                step;
            end
            begin
                display_result("ctrl_dut.changed", ctrl_dut.changed, 0, "CTL clear changed AFTER finish edge");
                display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL clear changed AFTER finish edge");
                check(ctrl_dut.changed === 0 && ctrl_update_en === 0, "CTL clear changed AFTER finish edge");
            end
        end
        finish_case;
    end
    endtask

    task CTL_06;
    begin
        test_case = 17;
        start_case;
        case_id="CTL-06";
        display_start("CTL-06");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            sel_tick=0;
            up_tick=0;
            down_tick=0;
            timeout_5s=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            current_state=1;
            // Spec v6 2.7.2: chu ky dau phien la capture (chup gia tri) -> thao tac dua vao sau capture
            step;
            @(negedge clk);
            up_tick=(1);
            down_tick=(0);
            begin
                step;
            end
            @(negedge clk);
            up_tick=0;
            down_tick=0;
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            current_state=1;
            // Spec v6 2.7.2: chu ky dau phien la capture (chup gia tri) -> thao tac dua vao sau capture
            step;
            @(negedge clk);
            up_tick=(0);
            down_tick=(1);
            begin
                step;
            end
            @(negedge clk);
            up_tick=0;
            down_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("ctrl_dut.changed", ctrl_dut.changed, 1, "CTL-06 undo still dirty");
            check(ctrl_dut.changed === 1, "CTL-06 undo still dirty");
        end
        begin
            @(negedge clk);
            current_state=3;
            timeout_5s=(0);
            sel_tick=!(0);
            #1;
            // Commit at next edge
            begin
                display_result("ctrl_dut.update_en", ctrl_update_en, 1, "CTL finish update BEFORE consuming edge");
                check(ctrl_update_en === 1, "CTL finish update BEFORE consuming edge");
            end
            begin
                step;
            end
            begin
                display_result("ctrl_dut.changed", ctrl_dut.changed, 0, "CTL clear changed AFTER finish edge");
                display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL clear changed AFTER finish edge");
                check(ctrl_dut.changed === 0 && ctrl_update_en === 0, "CTL clear changed AFTER finish edge");
            end
        end
        finish_case;
    end
    endtask

    // ------------------------------------------------------------------
    // Cac case bo sung theo Spec v6 muc 2.7 / 2.8 (review 11/2026)
    // ------------------------------------------------------------------
    task tc_reset;
    begin
        @(negedge clk);
        rst_n         = 0;
        current_state = 0;
        up_tick       = 0;
        down_tick     = 0;
        sel_tick      = 0;
        timeout_5s    = 0;
        bg_hour       = 12;
        bg_min        = 34;
        bg_sec        = 56;
        step;
        @(negedge clk);
        rst_n = 1;
        step;
    end
    endtask

    // Mot phien chinh 1 buoc tren edit_dut (cung trinh tu nhu EDT-04..08):
    // NORMAL -> chup BG = (h0,m0,s0) -> sang truong `st` -> 1 xung UP (up=1) hoac
    // DOWN (up=0) -> so SET voi (eh,em,es). Moi lan goi = 1 check.
    task edit_one;
        input [1:0]       st;
        input             up;
        input [4:0]       h0;
        input [5:0]       m0;
        input [5:0]       s0;
        input [4:0]       eh;
        input [5:0]       em;
        input [5:0]       es;
        input [8*240-1:0] msg;
    begin
        @(negedge clk);
        current_state = 0;
        up_tick       = 0;
        down_tick     = 0;
        bg_hour       = h0;
        bg_min        = m0;
        bg_sec        = s0;
        step;
        @(negedge clk);
        current_state = 1;
        step;
        step;
        @(negedge clk);
        current_state = st;
        up_tick       = up;
        down_tick     = !up;
        step;
        @(negedge clk);
        up_tick       = 0;
        down_tick     = 0;
        step;
        display_result("edit_dut.set_hour", edit_set_hour, eh, msg);
        display_result("edit_dut.set_min", edit_set_min, em, msg);
        display_result("edit_dut.set_sec", edit_set_sec, es, msg);
        check((edit_set_hour === eh) && (edit_set_min === em) && (edit_set_sec === es), msg);
    end
    endtask

    // NORMAL -> SET_HOUR, di qua chu ky capture
    task tc_enter;
    begin
        @(negedge clk);
        current_state = 1;
        step;
    end
    endtask

    // Mot xung su kien 1 chu ky (mask [0]=SEL [1]=UP [2]=DOWN) roi dat state moi
    task tc_event;
        input [2:0] mask;
        input [1:0] next_state;
    begin
        @(negedge clk);
        sel_tick  = mask[0];
        up_tick   = mask[1];
        down_tick = mask[2];
        step;
        @(negedge clk);
        sel_tick      = 0;
        up_tick       = 0;
        down_tick     = 0;
        current_state = next_state;
        step;
    end
    endtask

    // Spec v6 2.8: SEL dong thoi UP/DOWN -> chi chuyen truong, khong chinh
    task EDT_12;
    begin
        test_case = 22;
        start_case;
        case_id="EDT-12";
        display_start("EDT-12");
        tc_reset;
        tc_enter;
        tc_event(3'b011, 2);   // SEL+UP tai SET_HOUR, FSM sang SET_MIN
        display_result("timer_dut.set_hour", timer_set_hour, 12, "EDT-12 SEL+UP at HOUR: no edit");
        check(timer_set_hour === 12, "EDT-12 SEL+UP at HOUR: no edit");
        tc_event(3'b101, 3);   // SEL+DOWN tai SET_MIN, FSM sang SET_SEC
        display_result("timer_dut.set_min", timer_set_min, 34, "EDT-12 SEL+DOWN at MIN: no edit");
        check(timer_set_min === 34, "EDT-12 SEL+DOWN at MIN: no edit");
        check({timer_set_hour, timer_set_min, timer_set_sec} === {5'd12, 6'd34, 6'd56}, "EDT-12 all fields unchanged");
        finish_case;
    end
    endtask

    // Spec v6 (bo sung cho v5): SEL dong thoi UP/DOWN -> enable = 0, changed giu 0
    task CTL_07;
    begin
        test_case = 23;
        start_case;
        case_id="CTL-07";
        display_start("CTL-07");
        tc_reset;
        tc_enter;
        @(negedge clk);
        sel_tick = 1;
        up_tick  = 1;
        #1;
        display_result("ctrl_dut.enable", ctrl_enable, 0, "CTL-07 SEL+UP blocks enable");
        check(ctrl_enable === 0, "CTL-07 SEL+UP blocks enable");
        step;
        @(negedge clk);
        sel_tick      = 0;
        up_tick       = 0;
        current_state = 2;
        step;
        display_result("ctrl_dut.changed", ctrl_dut.changed, 0, "CTL-07 changed stays 0");
        check(ctrl_dut.changed === 0, "CTL-07 changed stays 0");
        @(negedge clk);
        current_state = 3;
        sel_tick      = 1;
        #1;
        display_result("ctrl_dut.update_en", ctrl_update_en, 0, "CTL-07 no commit at finish");
        check(ctrl_update_en === 0, "CTL-07 no commit at finish");
        step;
        @(negedge clk);
        sel_tick      = 0;
        current_state = 0;
        finish_case;
    end
    endtask

    // Spec v5: capture (reset cua edit_value) uu tien hon chinh; enable cua
    // controller khong xet capture nen changed = 1. Khong xay ra tai TOP vi
    // xung phim luon lech pha voi chu ky capture (rang buoc pha, spec v6 2.8).
    task CTL_08;
    begin
        test_case = 24;
        start_case;
        case_id="CTL-08";
        display_start("CTL-08");
        tc_reset;
        @(negedge clk);
        current_state = 1;
        up_tick       = 1;
        #1;
        display_result("edit_value.capture", timer_dut.u_edit_value.capture, 1, "CTL-08 capture cycle");
        display_result("ctrl_dut.enable", ctrl_enable, 1, "CTL-08 enable khong xet capture");
        check(timer_dut.u_edit_value.capture === 1 && ctrl_enable === 1, "CTL-08 capture cycle, enable = 1");
        step;
        display_result("timer_dut.set_hour", timer_set_hour, 12, "CTL-08 capture wins over UP");
        check({timer_set_hour, timer_set_min, timer_set_sec} === {5'd12, 6'd34, 6'd56}, "CTL-08 capture wins over UP");
        display_result("ctrl_dut.changed", ctrl_dut.changed, 1, "CTL-08 changed = 1 (bang Change v5)");
        check(ctrl_dut.changed === 1, "CTL-08 changed = 1 (bang Change v5)");
        @(negedge clk);
        up_tick       = 0;
        current_state = 3;
        sel_tick      = 1;
        #1;
        display_result("ctrl_dut.update_en", ctrl_update_en, 1, "CTL-08 finish commits snapshot");
        check(ctrl_update_en === 1, "CTL-08 finish commits snapshot");
        step;
        check({timer_saved_h, timer_saved_m, timer_saved_s} === {5'd12, 6'd34, 6'd56}, "CTL-08 BG = snapshot");
        @(negedge clk);
        sel_tick      = 0;
        current_state = 0;
        finish_case;
    end
    endtask

    // Spec v5 Finish_logic: finish = timeout_5s | (state_sec & sel_tick)
    task CTL_09;
        integer k;
        reg exp_f;
    begin
        test_case = 25;
        start_case;
        case_id="CTL-09";
        display_start("CTL-09");
        tc_reset;
        for (k = 0; k < 8; k = k + 1) begin
            @(negedge clk);
            current_state = k[2] ? 2'd3 : 2'd1;   // state_sec = k[2]
            timeout_5s    = k[1];
            sel_tick      = k[0];
            #1;
            exp_f = k[1] | (k[2] & k[0]);
            display_result("ctrl_dut.finish", ctrl_finish, exp_f, "CTL-09 finish truth table");
            check(ctrl_finish === exp_f, "CTL-09 finish truth table");
        end
        @(negedge clk);
        current_state = 0;
        timeout_5s    = 0;
        sel_tick      = 0;
        step;
        finish_case;
    end
    endtask

    // Spec v5 bang mux2_1: nguon chi phu thuoc current_state
    task MUX_03;
    begin
        test_case = 26;
        start_case;
        case_id="MUX-03";
        display_start("MUX-03");
        @(negedge clk);
        bg_hour      = 12;
        bg_min       = 34;
        bg_sec       = 56;
        mux_set_hour = 7;
        mux_set_min  = 8;
        mux_set_sec  = 9;
        current_state = 1;
        #1;
        check({mux_h_out, mux_m_out, mux_s_out} === {5'd7, 6'd8, 6'd9}, "MUX-03 SET_HOUR -> SET");
        @(negedge clk);
        bg_hour = 1; bg_min = 2; bg_sec = 3;     // nen thay doi khi dang chinh
        #1;
        display_result("mux_dut.h_out", mux_h_out, 7, "MUX-03 BG change ignored in edit mode");
        check({mux_h_out, mux_m_out, mux_s_out} === {5'd7, 6'd8, 6'd9}, "MUX-03 BG change ignored in edit mode");
        @(negedge clk);
        current_state = 0;
        mux_set_hour = 20; mux_set_min = 21; mux_set_sec = 22;   // SET thay doi o NORMAL
        #1;
        display_result("mux_dut.h_out", mux_h_out, 1, "MUX-03 SET change ignored in NORMAL");
        check({mux_h_out, mux_m_out, mux_s_out} === {5'd1, 6'd2, 6'd3}, "MUX-03 SET change ignored in NORMAL");
        @(negedge clk);
        bg_hour = 12; bg_min = 34; bg_sec = 56;
        mux_set_hour = 7; mux_set_min = 8; mux_set_sec = 9;
        finish_case;
    end
    endtask

    // Spec v5 bang mux2_1: chu ky dau phien (capture) hien thi SET cua phien truoc,
    // tu chu ky ke tiep hien thi ban chup moi.
    task TMR_03;
    begin
        test_case = 27;
        start_case;
        case_id="TMR-03";
        display_start("TMR-03");
        tc_reset;
        tc_enter;
        tc_event(3'b010, 1);       // phien 1: UP gio -> SET = 13:34:56
        @(negedge clk);
        current_state = 0;         // ket thuc phien (khong quan tam luu)
        step;
        @(negedge clk);
        bg_hour = 1;               // nen da chay sang gia tri khac
        bg_min  = 2;
        bg_sec  = 3;
        step;
        @(negedge clk);
        current_state = 1;         // chu ky capture phien 2
        #1;
        display_result("timer_dut.h_out", timer_h_out, 13, "TMR-03 capture cycle shows previous SET (v5)");
        display_result("timer_dut.s_out", timer_s_out, 56, "TMR-03 capture cycle shows previous SET (v5)");
        check({timer_h_out, timer_m_out, timer_s_out} === {5'd13, 6'd34, 6'd56}, "TMR-03 capture cycle shows previous SET (v5)");
        step;
        display_result("timer_dut.h_out", timer_h_out, 1, "TMR-03 next cycle shows new snapshot");
        check({timer_h_out, timer_m_out, timer_s_out} === {5'd1, 6'd2, 6'd3}, "TMR-03 next cycle shows new snapshot");
        check({timer_set_hour, timer_set_min, timer_set_sec} === {5'd1, 6'd2, 6'd3}, "TMR-03 SET = new snapshot");
        @(negedge clk);
        current_state = 0;
        finish_case;
    end
    endtask

    // Spec v6 2.7.2: nhip tang giay trung canh vao SET_HOUR -> chup gia tri sau tang;
    //             trung chinh canh capture -> chup gia tri truoc canh
    task TMR_04;
    begin
        test_case = 28;
        start_case;
        case_id="TMR-04";
        display_start("TMR-04");
        // (a) bg doi cung canh voi current_state 0 -> 1
        tc_reset;
        @(negedge clk);
        current_state = 1;
        bg_sec        = 57;
        step;
        display_result("timer_dut.set_sec", timer_set_sec, 57, "TMR-04a tick at entry edge -> capture new BG");
        check(timer_set_sec === 57, "TMR-04a tick at entry edge -> capture new BG");
        // (b) bg doi ngay tai canh capture
        tc_reset;
        @(negedge clk);
        current_state = 1;
        @(posedge clk);
        #1;
        bg_sec = 57;               // cap nhat ngay sau canh capture (nhu tick tai canh do)
        #1;
        display_result("timer_dut.set_sec", timer_set_sec, 56, "TMR-04b tick at capture edge -> capture pre-edge BG");
        check(timer_set_sec === 56, "TMR-04b tick at capture edge -> capture pre-edge BG");
        @(negedge clk);
        current_state = 0;
        finish_case;
    end
    endtask

    task MUX_01;
    begin
        test_case = 18;
        start_case;
        case_id="MUX-01";
        display_start("MUX-01");
        // Initial reset
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            bg_hour=12;
            bg_min=34;
            bg_sec=56;
            mux_set_hour=7;
            mux_set_min=8;
            mux_set_sec=9;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        #1;
        begin
            display_result("mux_dut.h_out", mux_h_out, 12, "MUX-01 select BG");
            display_result("mux_dut.m_out", mux_m_out, 34, "MUX-01 select BG");
            display_result("mux_dut.s_out", mux_s_out, 56, "MUX-01 select BG");
            check(mux_h_out === 12 && mux_m_out === 34 && mux_s_out === 56, "MUX-01 select BG");
        end
        finish_case;
    end
    endtask

    task MUX_02;
    begin
        test_case = 19;
        start_case;
        case_id="MUX-02";
        display_start("MUX-02");
        for(mux_i=1;mux_i<=3;mux_i=mux_i+1)
        begin
            @(negedge clk);
            current_state=mux_i;
            #1;
            begin
                display_result("mux_dut.h_out", mux_h_out, 7, "MUX-02 select SET in each edit state");
                display_result("mux_dut.m_out", mux_m_out, 8, "MUX-02 select SET in each edit state");
                display_result("mux_dut.s_out", mux_s_out, 9, "MUX-02 select SET in each edit state");
                check(mux_h_out === 7 && mux_m_out === 8 && mux_s_out === 9, "MUX-02 select SET in each edit state");
            end
        end
        finish_case;
    end
    endtask

    task TMR_01;
    begin
        test_case = 20;
        start_case;
        case_id="TMR-01";
        display_start("TMR-01");
        // Initial reset
        begin
            @(negedge clk);
            rst_n = 0;
            current_state=0;
            up_tick=0;
            down_tick=0;
            bg_hour=12;
            bg_min=34;
            bg_sec=56;
            sel_tick=0;
            timeout_5s=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            current_state=0;
            up_tick=0;
            down_tick=0;
            bg_hour=(12);
            bg_min=(34);
            bg_sec=(56);
            begin
                step;
            end
            @(negedge clk);
            current_state=1;
            begin
                step;
            end
            begin
                step;
            end
        end
        begin
            display_result("timer_dut.set_hour", timer_set_hour, 12, "TMR-01 capture new snapshot");
            display_result("timer_dut.set_min", timer_set_min, 34, "TMR-01 capture new snapshot");
            display_result("timer_dut.set_sec", timer_set_sec, 56, "TMR-01 capture new snapshot");
            check((timer_set_hour === (12)) && (timer_set_min === (34)) && (timer_set_sec === (56)), "TMR-01 capture new snapshot");
        end
        begin
            display_result("timer_dut.h_out", timer_h_out, 12, "TMR-01 display snapshot");
            display_result("timer_dut.m_out", timer_m_out, 34, "TMR-01 display snapshot");
            display_result("timer_dut.s_out", timer_s_out, 56, "TMR-01 display snapshot");
            check(timer_h_out === 12 && timer_m_out === 34 && timer_s_out === 56, "TMR-01 display snapshot");
        end
        @(negedge clk);
        bg_hour=7;
        bg_min=8;
        bg_sec=9;
        repeat(3)
        begin
            step;
        end
        begin
            display_result("timer_dut.set_hour", timer_set_hour, 12, "TMR-01 ignore running BG");
            display_result("timer_dut.set_min", timer_set_min, 34, "TMR-01 ignore running BG");
            display_result("timer_dut.set_sec", timer_set_sec, 56, "TMR-01 ignore running BG");
            check((timer_set_hour === (12)) && (timer_set_min === (34)) && (timer_set_sec === (56)), "TMR-01 ignore running BG");
        end
        begin
            display_result("timer_dut.h_out", timer_h_out, 12, "TMR-01 display holds");
            display_result("timer_dut.m_out", timer_m_out, 34, "TMR-01 display holds");
            display_result("timer_dut.s_out", timer_s_out, 56, "TMR-01 display holds");
            check(timer_h_out === 12 && timer_m_out === 34 && timer_s_out === 56, "TMR-01 display holds");
        end
        finish_case;
    end
    endtask

    task TMR_02;
    begin
        test_case = 21;
        start_case;
        case_id="TMR-02";
        display_start("TMR-02");
        // Finish and change combinations
        for(timer_i=0; timer_i < 8; timer_i = timer_i + 1)
        begin
            begin
                @(negedge clk);
                rst_n           = 0;
                current_state   = 0;
                up_tick         = 0;
                down_tick       = 0;
                bg_hour         = 12;
                bg_min          = 34;
                bg_sec          = 56;
                sel_tick        = 0;
                timeout_5s=0;
                begin
                    step;
                end
                @(negedge clk);
                rst_n = 1;
            end
            begin
                @(negedge clk);
                current_state=0;
                up_tick=0;
                down_tick=0;
                bg_hour=(12);
                bg_min=(34);
                bg_sec=(56);
                begin
                    step;
                end
                @(negedge clk);
                current_state=1;
                begin
                    step;
                end
                begin
                    step;
                end
            end
            if(timer_i>=4)
            begin
                @(negedge clk);
                current_state=(1);
                up_tick=(1);
                down_tick=(0);
                begin
                    step;
                end
                @(negedge clk);
                up_tick=0;
                down_tick=0;
                begin
                    step;
                end
            end
            timer_old_h = timer_set_hour;
            timer_old_m = timer_set_min;
            timer_old_s= timer_set_sec;
            @(negedge clk);
            current_state=3;
            timeout_5s=(timer_i % 4 >= 2);
            sel_tick=(timer_i % 4 < 2);
            up_tick=(timer_i % 2 == 0);
            down_tick=(timer_i % 2 == 1);
            #1;
            begin
                display_result("timer_dut.update_en", timer_update_en, timer_i  >= 4, "TMR-02 commit only earlier valid change");
                check(timer_update_en === (timer_i  >= 4), "TMR-02 commit only earlier valid change");
            end
            begin
                step;
            end
            begin
                display_result("timer_dut.set_hour", timer_set_hour, timer_old_h, "TMR-02 ignore edit at finish edge");
                display_result("timer_dut.set_min", timer_set_min, timer_old_m, "TMR-02 ignore edit at finish edge");
                display_result("timer_dut.set_sec", timer_set_sec, timer_old_s, "TMR-02 ignore edit at finish edge");
                check((timer_set_hour === (timer_old_h)) && (timer_set_min === (timer_old_m)) && (timer_set_sec === (timer_old_s)), "TMR-02 ignore edit at finish edge");
            end
            if(timer_i >= 4)
            begin
                display_result("timer_saved_h", timer_saved_h, timer_old_h, "TMR-02 BG loads pre-finish SET");
                display_result("timer_saved_m", timer_saved_m, timer_old_m, "TMR-02 BG loads pre-finish SET");
                display_result("timer_saved_s", timer_saved_s, timer_old_s, "TMR-02 BG loads pre-finish SET");
                check({timer_saved_h, timer_saved_m, timer_saved_s} === {timer_old_h, timer_old_m, timer_old_s}, "TMR-02 BG loads pre-finish SET");
            end
            else
            begin
                display_result("timer_saved_h", timer_saved_h, 0, "TMR-02 no commit for first edit at finish");
                display_result("timer_saved_m", timer_saved_m, 0, "TMR-02 no commit for first edit at finish");
                display_result("timer_saved_s", timer_saved_s, 0, "TMR-02 no commit for first edit at finish");
                check({timer_saved_h, timer_saved_m, timer_saved_s} === 17'd0, "TMR-02 no commit for first edit at finish");
            end
        end
        finish_case;
    end
    endtask

    // 4.4. Checks and monitors
    // Case tracking
    task start_case;
    begin
        errors_before_case=errors;
        checks_before_case=checks;
        pending_case=0;
    end
    endtask

    // NBA settling
    task check;
        input condition;
        input [8*240-1:0] message;
    begin
        checks = checks + 1;
        if (condition !== 1'b1)
        begin
            errors = errors + 1;
            display_check_fail(message);
        end
    end
    endtask

    task finish_case;
    begin
        // Monitor settling
        #3;
        if(errors != errors_before_case)
        begin
            failed_cases=failed_cases+1;
            display_case_fail;
        end
        else if(pending_case)
        begin
            pending_cases=pending_cases+1;
            display_case_pending;
        end
        else if(checks == checks_before_case)
        begin
            failed_cases=failed_cases+1;
            errors=errors+1;
            display_case_empty;
        end
        else
        begin
            passed_cases=passed_cases+1;
            display_case_pass;
        end
    end
    endtask

    initial
    begin
        #(1000000.0 * 2.0 * P_CLK_HALF);
        display_watchdog;
        $finish;
    end

    // 5. Log output
    task display_result;
        input [8*160-1:0] signal_name;
        input [63:0] actual;
        input [63:0] expected;
        input [8*240-1:0] message;
    begin
        if (actual === expected)
            $display("OUTPUT %0s time=%0t signal=%0s expected=%0d actual=%0d PASS | %0s", case_id, $time, signal_name, expected, actual, message);
        else
            $display("OUTPUT %0s time=%0t signal=%0s expected=%0d actual=%0d FAIL | %0s", case_id, $time, signal_name, expected, actual, message);
    end
    endtask

    task display_start;
        input [8*16-1:0] message;
    begin
        $display("START %0s time=%0t", message, $time);
    end
    endtask

    task report_summary;
    begin
        $display("CASES passed=%0d failed=%0d pending=%0d",passed_cases,failed_cases,pending_cases);
        $display("SUMMARY checks=%0d errors=%0d",checks,errors);
    end
    endtask

    task display_check_fail;
        input [8*240-1:0] message;
    begin
        $display("FAIL case=%0d time=%0t: %0s", test_case, $time, message);
    end
    endtask

    task display_case_fail;
    begin
        $display("CASE_RESULT %0s FAIL checks=%0d errors=%0d",case_id,checks-checks_before_case,errors-errors_before_case);
    end
    endtask

    task display_case_pending;
    begin
        $display("CASE_RESULT %0s NEEDS_DECISION",case_id);
    end
    endtask

    task display_case_empty;
    begin
        $display("CASE_RESULT %0s FAIL: no checks executed",case_id);
    end
    endtask

    task display_case_pass;
    begin
        $display("CASE_RESULT %0s PASS checks=%0d",case_id,checks-checks_before_case);
    end
    endtask

    task display_watchdog;
    begin
        $display("FAIL: simulation watchdog");
    end
    endtask

endmodule
