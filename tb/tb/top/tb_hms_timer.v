`timescale 1ns/1ps
module tb_hms_counter;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;

    reg clk;
    reg rst_n;
    reg sel_in;
    reg up_in;
    reg down_in;

    // 2. Test variables
    // 2.1. DUT outputs
    wire [4:0] h_out;
    wire [5:0] m_out;
    wire [5:0] s_out;

    // 2.2. Reference values
    integer ns;
    integer nu;
    integer nd;
    integer commits;
    integer bg_ticks;
    integer before_s;
    integer before_u;
    integer before_d;
    reg saw_collision;
    reg [4:0] saved_h;
    reg [5:0] saved_m;
    reg [5:0] saved_s;
    reg [1:0] before_state;
    reg [4:0] ref_h;
    reg [5:0] ref_m;
    reg [5:0] ref_s;

    // 2.3. Test control
    integer test_case;
    reg [8*16-1:0] case_id;
    integer i;
    integer guard;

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
    // Logical second: 4*200 clocks
    // Original button thresholds
    hms_timer #(
        .P_DIV_1KHZ           (4),
        .P_DIV_1HZ            (200),
        .P_DEBOUNCE_COUNT     (10),
        .P_DOUBLE_CLICK_COUNT (300)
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

    // 4. Test logic
    // 4.1. Clock and sequence
    initial
    begin
        clk=0;
    end

    always #P_CLK_HALF clk=~clk;

    initial
    begin
        checks=0;
        errors=0;
        passed_cases=0;
        failed_cases=0;
        pending_cases=0;
        test_case=0;
        rst_n=0;
        sel_in=0;
        up_in=0;
        down_in=0;
        SYS_01;
        SYS_02;
        SYS_03;
        SYS_04;
        SYS_05;
        SYS_06;
        SYS_07;
        SYS_08;
        SYS_09;
        SYS_10;
        test_case = 11;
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
    task SYS_01;
    begin
        test_case = 1;
        start_case;
        case_id="SYS-01";
        display_start("SYS-01");
        // Initial reset
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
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
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            display_result("h_out", h_out, 0, "SYS-01 start at zero");
            display_result("m_out", m_out, 0, "SYS-01 start at zero");
            display_result("s_out", s_out, 0, "SYS-01 start at zero");
            check({h_out,m_out,s_out} === 17'd0, "SYS-01 start at zero");
        end
        begin
            repeat((2500))
            begin
                step;
            end
        end
        #3;
        begin
            display_result("h_out", h_out, 0, "SYS-01 three logical seconds");
            display_result("m_out", m_out, 0, "SYS-01 three logical seconds");
            display_result("s_out", s_out, 3, "SYS-01 three logical seconds");
            display_result("tick_1hz pulse_count", bg_ticks, 3, "SYS-01 three logical seconds");
            check(h_out === 0 && m_out === 0 && s_out === 3 && bg_ticks === 3, "SYS-01 three logical seconds");
        end
        finish_case;
    end
    endtask

    task SYS_02;
    begin
        test_case = 2;
        start_case;
        case_id="SYS-02";
        display_start("SYS-02");
        // Continue from SYS-01
        begin
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
            end
        end
        begin
            repeat((20))
            begin
                step;
            end
        end
        begin
            display_result("dut.current_state", dut.current_state, 1, "SYS-02 no extra MIN transition");
            check(dut.current_state === 1, "SYS-02 no extra MIN transition");
        end
        finish_case;
    end
    endtask

    task SYS_03;
    begin
        test_case = 3;
        start_case;
        case_id="SYS-03";
        display_start("SYS-03");
        // Continue from SYS-02
        saved_h=dut.set_hour;
        saved_m=dut.set_min;
        saved_s=dut.set_sec;
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.set_hour", dut.set_hour, saved_h+5'd1, "SYS-03 UP hour only");
            display_result("dut.set_min", dut.set_min, saved_m, "SYS-03 UP hour only");
            display_result("dut.set_sec", dut.set_sec, saved_s, "SYS-03 UP hour only");
            check(dut.set_hour === saved_h+5'd1 && dut.set_min === saved_m && dut.set_sec === saved_s, "SYS-03 UP hour only");
        end
        begin
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.set_hour", dut.set_hour, saved_h, "SYS-03 DOWN hour");
            check(dut.set_hour === saved_h, "SYS-03 DOWN hour");
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.current_state", dut.current_state, 2, "SYS-03 select minute");
            check(dut.current_state === 2, "SYS-03 select minute");
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.set_hour", dut.set_hour, saved_h, "SYS-03 UP minute only");
            display_result("dut.set_min", dut.set_min, saved_m+6'd1, "SYS-03 UP minute only");
            display_result("dut.set_sec", dut.set_sec, saved_s, "SYS-03 UP minute only");
            check(dut.set_hour === saved_h && dut.set_min === saved_m+6'd1 && dut.set_sec === saved_s, "SYS-03 UP minute only");
        end
        begin
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.set_min", dut.set_min, saved_m, "SYS-03 DOWN minute");
            check(dut.set_min === saved_m, "SYS-03 DOWN minute");
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.current_state", dut.current_state, 3, "SYS-03 select second");
            check(dut.current_state === 3, "SYS-03 select second");
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.set_sec", dut.set_sec, saved_s+6'd1, "SYS-03 UP second");
            check(dut.set_sec === saved_s+6'd1, "SYS-03 UP second");
        end
        begin
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.set_sec", dut.set_sec, saved_s, "SYS-03 DOWN second");
            check(dut.set_sec === saved_s, "SYS-03 DOWN second");
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.current_state", dut.current_state, 0, "SYS-03 finish with SEL");
            check(dut.current_state === 0, "SYS-03 finish with SEL");
        end
        finish_case;
    end
    endtask

    task SYS_04;
    begin
        test_case = 4;
        start_case;
        case_id="SYS-04";
        display_start("SYS-04");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
            end
        end
        begin
            guard=0;
            while(dut.current_state !== 0 && guard<5000)
            begin
                begin
                    step;
                end
                guard=guard+1;
            end
            begin
                display_result("dut.current_state", dut.current_state, 0, "SYS timeout returns NORMAL");
                check(dut.current_state === 0, "SYS timeout returns NORMAL");
            end
        end
        #3;
        begin
            display_result("update_en pulse_count", commits, 0, "SYS-04 unchanged snapshot never committed");
            check(commits === 0, "SYS-04 unchanged snapshot never committed");
        end
        begin
            display_result("h_out", h_out, dut.bg_hour, "SYS-04 display running BG");
            display_result("m_out", m_out, dut.bg_min, "SYS-04 display running BG");
            display_result("s_out", s_out, dut.bg_sec, "SYS-04 display running BG");
            check({h_out,m_out,s_out} === {dut.bg_hour,dut.bg_min,dut.bg_sec}, "SYS-04 display running BG");
        end
        finish_case;
    end
    endtask

    task SYS_05;
    begin
        test_case = 5;
        start_case;
        case_id="SYS-05";
        display_start("SYS-05");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
            end
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        saved_h=dut.set_hour;
        saved_m=dut.set_min;
        saved_s=dut.set_sec;
        begin
            guard=0;
            while(dut.current_state !== 0 && guard<5000)
            begin
                begin
                    step;
                end
                guard=guard+1;
            end
            begin
                display_result("dut.current_state", dut.current_state, 0, "SYS timeout returns NORMAL");
                check(dut.current_state === 0, "SYS timeout returns NORMAL");
            end
        end
        #3;
        begin
            display_result("update_en pulse_count", commits, 1, "SYS-05 exactly one commit");
            check(commits === 1, "SYS-05 exactly one commit");
        end
        begin
            display_result("dut.bg_hour", dut.bg_hour, saved_h, "SYS-05 commit snapshot at timeout");
            display_result("dut.bg_min", dut.bg_min, saved_m, "SYS-05 commit snapshot at timeout");
            display_result("dut.bg_sec", dut.bg_sec, saved_s, "SYS-05 commit snapshot at timeout");
            check({dut.bg_hour,dut.bg_min,dut.bg_sec} === {saved_h,saved_m,saved_s}, "SYS-05 commit snapshot at timeout");
        end
        finish_case;
    end
    endtask

    task SYS_06;
    begin
        test_case = 6;
        start_case;
        case_id="SYS-06";
        display_start("SYS-06");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
            end
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.current_state", dut.current_state, 3, "SYS-06 reach SEC");
            check(dut.current_state === 3, "SYS-06 reach SEC");
        end
        saved_h=dut.set_hour;
        saved_m=dut.set_min;
        saved_s=dut.set_sec;
        // BG load priority
        // Button paths: SYS-02/03/05/07
        @(negedge clk);
        force dut.sel_tick=1'b1;
        force dut.tick_1hz=1'b1;
        #1;
        begin
            display_result("dut.update_en", dut.update_en, 1, "SYS-06 finish valid before edge");
            check(dut.update_en === 1, "SYS-06 finish valid before edge");
        end
        begin
            step;
        end
        #3;
        begin
            display_result("saw_collision", saw_collision, 1, "SYS-06 collision actually exercised");
            display_result("update_en pulse_count", commits, 1, "SYS-06 collision actually exercised");
            check(saw_collision === 1 && commits === 1, "SYS-06 collision actually exercised");
        end
        begin
            display_result("dut.bg_hour", dut.bg_hour, saved_h, "SYS-06 load without extra second");
            display_result("dut.bg_min", dut.bg_min, saved_m, "SYS-06 load without extra second");
            display_result("dut.bg_sec", dut.bg_sec, saved_s, "SYS-06 load without extra second");
            check({dut.bg_hour,dut.bg_min,dut.bg_sec} === {saved_h,saved_m,saved_s}, "SYS-06 load without extra second");
        end
        @(negedge clk);
        release dut.sel_tick;
        release dut.tick_1hz;
        finish_case;
    end
    endtask

    task SYS_07;
    begin
        test_case = 7;
        start_case;
        case_id="SYS-07";
        display_start("SYS-07");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
            end
        end
        for(i=0;i<3;i=i+1)
        begin
            #3;
            before_s=ns;
            before_u=nu;
            before_d=nd;
            begin
                @(negedge clk);
                case((i))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((8))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case((i))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((8))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case((i))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((8))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case((i))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((8))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case((i))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((300))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case((i))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            #3;
            begin
                display_result("sel_tick pulse_count", ns-before_s, i==0, "SYS-07 bounce and hold create one tick");
                display_result("up_tick pulse_count", nu-before_u, i==1, "SYS-07 bounce and hold create one tick");
                display_result("down_tick pulse_count", nd-before_d, i==2, "SYS-07 bounce and hold create one tick");
                check(ns-before_s === (i==0) && nu-before_u === (i==1) && nd-before_d === (i==2), "SYS-07 bounce and hold create one tick");
            end
        end
        finish_case;
    end
    endtask

    task SYS_08;
    begin
        test_case = 8;
        start_case;
        case_id="SYS-08";
        display_start("SYS-08");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            case((0))
                0: sel_in=(1);
                1: up_in=(1);
                2: down_in=(1);
            endcase
        end
        begin
            repeat((16))
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            #2;
            begin
                check_output_01;
            end
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            display_result("dut.u_button.u_double_click.value_flag", dut.u_button.u_double_click.value_flag, 1, "SYS-08 pending first click");
            check(dut.u_button.u_double_click.value_flag === 1, "SYS-08 pending first click");
        end
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            #2;
            begin
                check_output_01;
            end
        end
        begin
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
            end
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            #2;
            begin
                check_output_01;
            end
        end
        finish_case;
    end
    endtask

    task SYS_09;
    begin
        test_case = 9;
        start_case;
        case_id="SYS-09";
        display_start("SYS-09");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        for(i=0;i<3;i=i+1)
        begin
            begin
                begin
                    begin
                        @(negedge clk);
                        case(((0)))
                            0: sel_in=(1);
                            1: up_in=(1);
                            2: down_in=(1);
                        endcase
                    end
                    begin
                        repeat((56))
                        begin
                            step;
                        end
                    end
                    begin
                        @(negedge clk);
                        case(((0)))
                            0: sel_in=(0);
                            1: up_in=(0);
                            2: down_in=(0);
                        endcase
                    end
                    begin
                        repeat((56))
                        begin
                            step;
                        end
                    end
                end
                begin
                    begin
                        @(negedge clk);
                        case(((0)))
                            0: sel_in=(1);
                            1: up_in=(1);
                            2: down_in=(1);
                        endcase
                    end
                    begin
                        repeat((56))
                        begin
                            step;
                        end
                    end
                    begin
                        @(negedge clk);
                        case(((0)))
                            0: sel_in=(0);
                            1: up_in=(0);
                            2: down_in=(0);
                        endcase
                    end
                    begin
                        repeat((56))
                        begin
                            step;
                        end
                    end
                end
                begin
                    display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                    check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
                end
            end
            begin
                display_result("dut.set_hour", dut.set_hour, dut.bg_hour, "SYS-09 fresh snapshot");
                display_result("dut.set_min", dut.set_min, dut.bg_min, "SYS-09 fresh snapshot");
                display_result("dut.set_sec", dut.set_sec, dut.bg_sec, "SYS-09 fresh snapshot");
                check({dut.set_hour,dut.set_min,dut.set_sec} === {dut.bg_hour,dut.bg_min,dut.bg_sec}, "SYS-09 fresh snapshot");
            end
            begin
                display_result("dut.u_timer_counter.u_controller.changed", dut.u_timer_counter.u_controller.changed, 0, "SYS-09 clear old dirty flag");
                check(dut.u_timer_counter.u_controller.changed === 0, "SYS-09 clear old dirty flag");
            end
            begin
                begin
                    @(negedge clk);
                    case(((1)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((1)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                guard=0;
                while(dut.current_state !== 0 && guard<5000)
                begin
                    begin
                        step;
                    end
                    guard=guard+1;
                end
                begin
                    display_result("dut.current_state", dut.current_state, 0, "SYS timeout returns NORMAL");
                    check(dut.current_state === 0, "SYS timeout returns NORMAL");
                end
            end
            #3;
            begin
                display_result("dut.u_timer_counter.u_controller.changed", dut.u_timer_counter.u_controller.changed, 0, "SYS-09 flag cleared after save");
                check(dut.u_timer_counter.u_controller.changed === 0, "SYS-09 flag cleared after save");
            end
        end
        finish_case;
    end
    endtask

    task SYS_10;
    begin
        test_case = 10;
        start_case;
        case_id="SYS-10";
        display_start("SYS-10");
        // Case setup
        begin
            @(negedge clk);
            rst_n = 0;
            sel_in=0;
            up_in=0;
            down_in=0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        // Continuous system checks
        begin
            repeat((1700))
            begin
                step;
            end
        end
        begin
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(1);
                        1: up_in=(1);
                        2: down_in=(1);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
                begin
                    @(negedge clk);
                    case(((0)))
                        0: sel_in=(0);
                        1: up_in=(0);
                        2: down_in=(0);
                    endcase
                end
                begin
                    repeat((56))
                    begin
                        step;
                    end
                end
            end
            begin
                display_result("dut.current_state", dut.current_state, 1, "SYS enter SET_HOUR after double click");
                check(dut.current_state === 1, "SYS enter SET_HOUR after double click");
            end
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((2)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((1)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(1);
                    1: up_in=(1);
                    2: down_in=(1);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
            begin
                @(negedge clk);
                case(((0)))
                    0: sel_in=(0);
                    1: up_in=(0);
                    2: down_in=(0);
                endcase
            end
            begin
                repeat((56))
                begin
                    step;
                end
            end
        end
        begin
            repeat((900))
            begin
                step;
            end
        end
        #3;
        begin
            display_result("outputs_known", ((^ {h_out,m_out,s_out}) !== 1'bx), 1, "SYS-10 known and valid output domain");
            display_range("h_out", h_out, 23, "SYS-10 known and valid output domain");
            display_range("m_out", m_out, 59, "SYS-10 known and valid output domain");
            display_range("s_out", s_out, 59, "SYS-10 known and valid output domain");
            check((^ {h_out,m_out,s_out}) !== 1'bx && h_out<=23 && m_out<=59 && s_out<=59, "SYS-10 known and valid output domain");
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

    always @(posedge clk)
    begin
        if(!rst_n)
        begin
            ref_h=0;
            ref_m=0;
            ref_s=0;
            ns=0;
            nu=0;
            nd=0;
            commits=0;
            bg_ticks=0;
            saw_collision=0;
        end
        else
        begin
            if(dut.update_en === 1'b1)
            begin
                ref_h=dut.set_hour;
                ref_m=dut.set_min;
                ref_s=dut.set_sec;
                commits=commits+1;
                if(dut.tick_1hz === 1'b1) saw_collision=1;
            end
            else if(dut.tick_1hz === 1'b1)
            begin
                bg_ticks=bg_ticks+1;
                if(ref_s==59)
                begin
                    ref_s=0;
                    if(ref_m==59)
                    begin
                        ref_m=0;
                        if(ref_h==23) ref_h=0;
                        else ref_h=ref_h+1;
                    end
                    else ref_m=ref_m+1;
                end
                else ref_s=ref_s+1;
            end
        end
        #2;
        if(rst_n)
        begin
            if(dut.sel_tick === 1'b1) ns=ns+1;
            if(dut.up_tick === 1'b1) nu=nu+1;
            if(dut.down_tick === 1'b1) nd=nd+1;
            if({dut.bg_hour,dut.bg_min,dut.bg_sec} !== {ref_h,ref_m,ref_s})
            begin
                errors=errors+1;
                display_fail_01;
            end
            if((^ {h_out,m_out,s_out}) === 1'bx || h_out>23 || m_out>59 || s_out>59)
            begin
                errors=errors+1;
                display_fail_02;
            end
        end
    end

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

    task check_output_01;
    begin
        display_result("dut.current_state", dut.current_state, 0, "SYS-08 reset");
        display_result("dut.u_timer_counter.u_controller.changed", dut.u_timer_counter.u_controller.changed, 0, "SYS-08 reset");
        display_result("dut.u_timeout_5s_counter.count", dut.u_timeout_5s_counter.count, 0, "SYS-08 reset");
        display_result("dut.u_button.u_double_click.value_flag", dut.u_button.u_double_click.value_flag, 0, "SYS-08 reset");
        display_result("dut.u_button.u_debounce_sel.count", dut.u_button.u_debounce_sel.count, 0, "SYS-08 reset");
        display_result("dut.u_button.u_debounce_up.count", dut.u_button.u_debounce_up.count, 0, "SYS-08 reset");
        display_result("dut.u_button.u_debounce_down.count", dut.u_button.u_debounce_down.count, 0, "SYS-08 reset");
        display_result("dut.u_clock_divider.count_1khz", dut.u_clock_divider.count_1khz, 0, "SYS-08 reset");
        display_result("dut.u_clock_divider.count_1hz", dut.u_clock_divider.count_1hz, 0, "SYS-08 reset");
        display_result("h_out", h_out, 0, "SYS-08 reset");
        display_result("m_out", m_out, 0, "SYS-08 reset");
        display_result("s_out", s_out, 0, "SYS-08 reset");
        checks = checks + 1;
        if ((dut.current_state === 0 && dut.u_timer_counter.u_controller.changed === 0 &&
        dut.u_timeout_5s_counter.count === 0 && dut.u_button.u_double_click.value_flag === 0 &&
        dut.u_button.u_debounce_sel.count === 0 && dut.u_button.u_debounce_up.count === 0 &&
        dut.u_button.u_debounce_down.count === 0 && dut.u_clock_divider.count_1khz === 0 &&
        dut.u_clock_divider.count_1hz === 0 && {h_out,m_out,s_out} === 17'd0) !== 1'b1)
        begin
            errors = errors + 1;
            display_fail_05;
        end
    end
    endtask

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

    task display_range;
        input [8*160-1:0] signal_name;
        input [63:0] actual;
        input [63:0] maximum;
        input [8*240-1:0] message;
    begin
        $display("OUTPUT %0s time=%0t signal=%0s expected=0..%0d actual=%0d match=%b | %0s", case_id, $time, signal_name, maximum, actual, (actual <= maximum), message);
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

    task display_fail_01;
    begin
        display_result("dut.bg_hour", dut.bg_hour, ref_h, "Background reference");
        display_result("dut.bg_min", dut.bg_min, ref_m, "Background reference");
        display_result("dut.bg_sec", dut.bg_sec, ref_s, "Background reference");
        $display("FAIL: SYS background reference mismatch t=%0t",$time);
    end
    endtask

    task display_fail_02;
    begin
        display_range("h_out", h_out, 23, "Output domain");
        display_range("m_out", m_out, 59, "Output domain");
        display_range("s_out", s_out, 59, "Output domain");
        $display("FAIL: SYS-10 output unknown/out of range t=%0t",$time);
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

    task display_fail_05;
    begin
        $display("FAIL case=%0d time=%0t: %0s", test_case, $time, "SYS-08 reset clears state, flags, counters, display");
    end
    endtask

endmodule
