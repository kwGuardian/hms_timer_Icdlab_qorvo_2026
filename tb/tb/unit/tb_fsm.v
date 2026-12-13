`timescale 1ns/1ps
module tb_fsm;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;

    reg clk;
    reg rst_n;
    reg sel_tick;
    reg sel_double_tick;
    reg timeout_5s;

    // 2. Test variables
    // 2.1. DUT outputs
    wire [1:0] current_state;

    // 2.3. Test control
    integer test_case;
    reg [8*16-1:0] case_id;
    integer i;
    integer st;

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
    fsm dut (
        .clk             (clk),
        .rst_n           (rst_n),
        .sel_tick        (sel_tick),
        .sel_double_tick (sel_double_tick),
        .timeout_5s      (timeout_5s),
        .current_state   (current_state)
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
        sel_tick        = 0;
        sel_double_tick = 0;
        timeout_5s      = 0;
        FSM_01;
        FSM_02;
        FSM_03;
        FSM_04;
        FSM_05;
        FSM_06;
        FSM_07;
        FSM_08;
        FSM_09;
        FSM_10;
        FSM_11;
        test_case = 12;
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
    task FSM_01;
    begin
        test_case = 1;
        start_case;
        case_id="FSM-01";
        display_start("FSM-01");
        begin
            @(negedge clk);
            rst_n           = 0;
            sel_tick        = 0;
            sel_double_tick = 0;
            timeout_5s      = 0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            begin
                @(negedge clk);
                sel_double_tick = 1;
                begin
                    step;
                end
                @(negedge clk);
                sel_double_tick = 0;
                begin
                    step;
                end
            end
            if((3) >= 2)
            begin
                @(negedge clk);
                sel_tick = 1;
                begin
                    step;
                end
                @(negedge clk);
                sel_tick = 0;
                begin
                    step;
                end
            end
            if((3) >= 3)
            begin
                @(negedge clk);
                sel_tick = 1;
                begin
                    step;
                end
                @(negedge clk);
                sel_tick = 0;
                begin
                    step;
                end
            end
        end
        @(negedge clk);
        rst_n = 0;
        #1;
        begin
            display_result("current_state", current_state, 0, "FSM-01 async reset");
            check(current_state === 0, "FSM-01 async reset");
        end
        @(negedge clk);
        rst_n = 1;
        finish_case;
    end
    endtask

    task FSM_02;
    begin
        test_case = 2;
        start_case;
        case_id="FSM-02";
        display_start("FSM-02");
        // Keep previous state
        begin
            @(negedge clk);
            sel_tick=1;
            begin
                step;
            end
            @(negedge clk);
            sel_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("current_state", current_state, 0, "FSM-02 single click in NORMAL");
            check(current_state === 0, "FSM-02 single click in NORMAL");
        end
        finish_case;
    end
    endtask

    task FSM_03;
    begin
        test_case = 3;
        start_case;
        case_id="FSM-03";
        display_start("FSM-03");
        // Keep previous state
        begin
            @(negedge clk);
            sel_double_tick=1;
            begin
                step;
            end
            @(negedge clk);
            sel_double_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("current_state", current_state, 1, "FSM-03 enter SET_HOUR");
            check(current_state === 1, "FSM-03 enter SET_HOUR");
        end
        finish_case;
    end
    endtask

    task FSM_04;
    begin
        test_case = 4;
        start_case;
        case_id="FSM-04";
        display_start("FSM-04");
        // Keep previous state
        begin
            @(negedge clk);
            sel_tick=1;
            begin
                step;
            end
            @(negedge clk);
            sel_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("current_state", current_state, 2, "FSM-04 HOUR to MIN");
            check(current_state === 2, "FSM-04 HOUR to MIN");
        end
        finish_case;
    end
    endtask

    task FSM_05;
    begin
        test_case = 5;
        start_case;
        case_id="FSM-05";
        display_start("FSM-05");
        // Keep previous state
        begin
            @(negedge clk);
            sel_tick=1;
            begin
                step;
            end
            @(negedge clk);
            sel_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("current_state", current_state, 3, "FSM-05 MIN to SEC");
            check(current_state === 3, "FSM-05 MIN to SEC");
        end
        finish_case;
    end
    endtask

    task FSM_06;
    begin
        test_case = 6;
        start_case;
        case_id="FSM-06";
        display_start("FSM-06");
        // Keep previous state
        begin
            @(negedge clk);
            sel_tick=1;
            begin
                step;
            end
            @(negedge clk);
            sel_tick=0;
            begin
                step;
            end
        end
        begin
            display_result("current_state", current_state, 0, "FSM-06 SEC to NORMAL per plan");
            check(current_state === 0, "FSM-06 SEC to NORMAL per plan");
        end
        finish_case;
    end
    endtask

    task FSM_07;
    begin
        test_case = 7;
        start_case;
        case_id="FSM-07";
        display_start("FSM-07");
        for(st=1; st<=3; st=st+1)
        begin
            begin
                @(negedge clk);
                rst_n = 0;
                sel_tick=0;
                sel_double_tick=0;
                timeout_5s=0;
                begin
                    step;
                end
                @(negedge clk);
                rst_n = 1;
            end
            begin
                begin
                    @(negedge clk);
                    sel_double_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_double_tick=0;
                    begin
                        step;
                    end
                end
                if((st)>=2)
                begin
                    @(negedge clk);
                    sel_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_tick=0;
                    begin
                        step;
                    end
                end
                if((st)>=3)
                begin
                    @(negedge clk);
                    sel_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_tick=0;
                    begin
                        step;
                    end
                end
            end
            @(negedge clk);
            timeout_5s=1;
            begin
                step;
            end
            begin
                display_result("current_state", current_state, 0, "FSM-07 timeout in each edit state");
                check(current_state === 0, "FSM-07 timeout in each edit state");
            end
        end
        finish_case;
    end
    endtask

    task FSM_08;
    begin
        test_case = 8;
        start_case;
        case_id="FSM-08";
        display_start("FSM-08");
        for(st=1; st<=3; st=st+1)
        begin
            begin
                @(negedge clk);
                rst_n = 0;
                sel_tick=0;
                sel_double_tick=0;
                timeout_5s=0;
                begin
                    step;
                end
                @(negedge clk);
                rst_n = 1;
            end
            begin
                begin
                    @(negedge clk);
                    sel_double_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_double_tick=0;
                    begin
                        step;
                    end
                end
                if((st)>=2)
                begin
                    @(negedge clk);
                    sel_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_tick=0;
                    begin
                        step;
                    end
                end
                if((st)>=3)
                begin
                    @(negedge clk);
                    sel_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_tick=0;
                    begin
                        step;
                    end
                end
            end
            @(negedge clk);
            timeout_5s=1;
            sel_tick=1;
            begin
                step;
            end
            begin
                display_result("current_state", current_state, 0, "FSM-08 timeout priority");
                check(current_state === 0, "FSM-08 timeout priority");
            end
        end
        finish_case;
    end
    endtask

    task FSM_09;
    begin
        test_case = 9;
        start_case;
        case_id="FSM-09";
        display_start("FSM-09");
        repeat(5)
        begin
            step;
        end
        begin
            display_result("current_state", current_state, 0, "FSM-09 hold NORMAL");
            check(current_state === 0, "FSM-09 hold NORMAL");
        end
        for(st=1; st<=3; st=st+1)
        begin
            begin
                @(negedge clk);
                rst_n = 0;
                sel_tick=0;
                sel_double_tick=0;
                timeout_5s=0;
                begin
                    step;
                end
                @(negedge clk);
                rst_n = 1;
            end
            begin
                begin
                    @(negedge clk);
                    sel_double_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_double_tick=0;
                    begin
                        step;
                    end
                end
                if((st)>=2)
                begin
                    @(negedge clk);
                    sel_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_tick=0;
                    begin
                        step;
                    end
                end
                if((st)>=3)
                begin
                    @(negedge clk);
                    sel_tick=1;
                    begin
                        step;
                    end
                    @(negedge clk);
                    sel_tick=0;
                    begin
                        step;
                    end
                end
            end
            repeat(5)
            begin
                step;
            end
            begin
                display_result("current_state", current_state, st[1:0], "FSM-09 hold edit state");
                check(current_state === st[1:0], "FSM-09 hold edit state");
            end
        end
        finish_case;
    end
    endtask

    // ------------------------------------------------------------------
    // Cac case bo sung theo Spec v6 muc 2.5.2 (review 11/2026)
    // ------------------------------------------------------------------
    task fsm_reset;
    begin
        @(negedge clk);
        rst_n           = 0;
        sel_tick        = 0;
        sel_double_tick = 0;
        timeout_5s      = 0;
        step;
        @(negedge clk);
        rst_n = 1;
    end
    endtask

    task pulse_sel;
    begin
        @(negedge clk);
        sel_tick = 1;
        step;
        @(negedge clk);
        sel_tick = 0;
        step;
    end
    endtask

    task pulse_double;
    begin
        @(negedge clk);
        sel_double_tick = 1;
        step;
        @(negedge clk);
        sel_double_tick = 0;
        step;
    end
    endtask

    // sel_double_tick duoc bo qua khi da o che do cai dat
    task FSM_10;
    begin
        test_case = 10;
        start_case;
        case_id="FSM-10";
        display_start("FSM-10");
        for (st = 1; st <= 3; st = st + 1) begin
            fsm_reset;
            pulse_double;
            if (st >= 2) pulse_sel;
            if (st >= 3) pulse_sel;
            pulse_double;
            display_result("current_state", current_state, st[1:0], "FSM-10 double ignored in edit state");
            check(current_state === st[1:0], "FSM-10 double ignored in edit state");
        end
        finish_case;
    end
    endtask

    // NORMAL: sel_tick va sel_double_tick cung chu ky -> chi vao SET_HOUR
    task FSM_11;
    begin
        test_case = 11;
        start_case;
        case_id="FSM-11";
        display_start("FSM-11");
        fsm_reset;
        @(negedge clk);
        sel_tick        = 1;
        sel_double_tick = 1;
        step;
        @(negedge clk);
        sel_tick        = 0;
        sel_double_tick = 0;
        step;
        display_result("current_state", current_state, 1, "FSM-11 SEL+double in NORMAL -> SET_HOUR only");
        check(current_state === 1, "FSM-11 SEL+double in NORMAL -> SET_HOUR only");
        finish_case;
    end
    endtask

    // 4.4. Checks and monitors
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

    task start_case;
    begin
        errors_before_case = errors;
        checks_before_case = checks;
        pending_case = 0;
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
