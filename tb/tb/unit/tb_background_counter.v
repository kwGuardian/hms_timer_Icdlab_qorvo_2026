`timescale 1ns/1ps
module tb_background_counter;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;

    reg clk;
    reg rst_n;
    reg tick_1hz;
    reg update_en;
    reg [4:0] set_hour;
    reg [5:0] set_min;
    reg [5:0] set_sec;

    // 2. Test variables
    // 2.1. DUT outputs
    wire [4:0] bg_hour;
    wire [5:0] bg_min;
    wire [5:0] bg_sec;

    // 2.3. Test control
    integer test_case;
    reg [8*16-1:0] case_id;
    integer i;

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
    background_counter dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1hz  (tick_1hz),
        .update_en (update_en),
        .set_hour  (set_hour),
        .set_min   (set_min),
        .set_sec   (set_sec),
        .bg_hour   (bg_hour),
        .bg_min    (bg_min),
        .bg_sec    (bg_sec)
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
        tick_1hz        = 0;
        update_en       = 0;
        set_hour        = 0;
        set_min         = 0;
        set_sec         = 0;
        BG_01;
        BG_02;
        BG_03;
        BG_04;
        BG_05;
        BG_06;
        BG_07;
        BG_08;
        BG_09;
        test_case = 10;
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
    task BG_01;
    begin
        test_case = 1;
        start_case;
        case_id="BG-01";
        display_start("BG-01");
        // Initial reset
        begin
            @(negedge clk);
            rst_n = 0;
            tick_1hz= 0;
            update_en= 0;
            set_hour= 0;
            set_min= 0;
            set_sec= 0;
            begin
                step;
            end
            @(negedge clk);
            rst_n = 1;
        end
        begin
            @(negedge clk);
            set_hour=(12);
            set_min=(34);
            set_sec=(56);
            update_en=1;
            begin
                step;
            end
            @(negedge clk);
            update_en=0;
            begin
                step;
            end
        end
        @(negedge clk);
        rst_n=0;
        #1;
        begin
            display_result("bg_hour", bg_hour, 0, "BG-01 reset");
            display_result("bg_min", bg_min, 0, "BG-01 reset");
            display_result("bg_sec", bg_sec, 0, "BG-01 reset");
            check((bg_hour === (0)) && (bg_min === (0)) && (bg_sec === (0)), "BG-01 reset");
        end
        @(negedge clk);
        rst_n = 1;
        finish_case;
    end
    endtask

    task BG_02;
    begin
        test_case = 2;
        start_case;
        case_id="BG-02";
        display_start("BG-02");
        begin
            @(negedge clk);
            set_hour=(12);
            set_min=(34);
            set_sec=(56);
            update_en=1;
            begin
                step;
            end
            @(negedge clk);
            update_en=0;
            begin
                step;
            end
        end
        repeat(10)
        begin
            step;
        end
        begin
            display_result("bg_hour", bg_hour, 12, "BG-02 hold");
            display_result("bg_min", bg_min, 34, "BG-02 hold");
            display_result("bg_sec", bg_sec, 56, "BG-02 hold");
            check((bg_hour === (12)) && (bg_min === (34)) && (bg_sec === (56)), "BG-02 hold");
        end
        finish_case;
    end
    endtask

    task BG_03;
    begin
        test_case = 3;
        start_case;
        case_id="BG-03";
        display_start("BG-03");
        begin
            @(negedge clk);
            set_hour=(12);
            set_min=(34);
            set_sec=(58);
            update_en=1;
            begin
                step;
            end
            @(negedge clk);
            update_en=0;
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            tick_1hz=1;
            begin
                step;
            end
            @(negedge clk);
            tick_1hz=0;
            begin
                step;
            end
        end
        begin
            display_result("bg_hour", bg_hour, 12, "BG-03 increment second");
            display_result("bg_min", bg_min, 34, "BG-03 increment second");
            display_result("bg_sec", bg_sec, 59, "BG-03 increment second");
            check((bg_hour === (12)) && (bg_min === (34)) && (bg_sec === (59)), "BG-03 increment second");
        end
        finish_case;
    end
    endtask

    task BG_04;
    begin
        test_case = 4;
        start_case;
        case_id="BG-04";
        display_start("BG-04");
        // BG-03 ends at 12:34:59
        begin
            @(negedge clk);
            tick_1hz=1;
            begin
                step;
            end
            @(negedge clk);
            tick_1hz=0;
            begin
                step;
            end
        end
        begin
            display_result("bg_hour", bg_hour, 12, "BG-04 carry minute");
            display_result("bg_min", bg_min, 35, "BG-04 carry minute");
            display_result("bg_sec", bg_sec, 0, "BG-04 carry minute");
            check((bg_hour === (12)) && (bg_min === (35)) && (bg_sec === (0)), "BG-04 carry minute");
        end
        finish_case;
    end
    endtask

    task BG_05;
    begin
        test_case = 5;
        start_case;
        case_id="BG-05";
        display_start("BG-05");
        begin
            @(negedge clk);
            set_hour=(12);
            set_min=(59);
            set_sec=(59);
            update_en=1;
            begin
                step;
            end
            @(negedge clk);
            update_en=0;
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            tick_1hz=1;
            begin
                step;
            end
            @(negedge clk);
            tick_1hz=0;
            begin
                step;
            end
        end
        begin
            display_result("bg_hour", bg_hour, 13, "BG-05 carry hour");
            display_result("bg_min", bg_min, 0, "BG-05 carry hour");
            display_result("bg_sec", bg_sec, 0, "BG-05 carry hour");
            check((bg_hour === (13)) && (bg_min === (0)) && (bg_sec === (0)), "BG-05 carry hour");
        end
        finish_case;
    end
    endtask

    task BG_06;
    begin
        test_case = 6;
        start_case;
        case_id="BG-06";
        display_start("BG-06");
        begin
            @(negedge clk);
            set_hour=(23);
            set_min=(59);
            set_sec=(59);
            update_en=1;
            begin
                step;
            end
            @(negedge clk);
            update_en=0;
            begin
                step;
            end
        end
        begin
            @(negedge clk);
            tick_1hz=1;
            begin
                step;
            end
            @(negedge clk);
            tick_1hz=0;
            begin
                step;
            end
        end
        begin
            display_result("bg_hour", bg_hour, 0, "BG-06 wrap day");
            display_result("bg_min", bg_min, 0, "BG-06 wrap day");
            display_result("bg_sec", bg_sec, 0, "BG-06 wrap day");
            check((bg_hour === (0)) && (bg_min === (0)) && (bg_sec === (0)), "BG-06 wrap day");
        end
        finish_case;
    end
    endtask

    task BG_07;
    begin
        test_case = 7;
        start_case;
        case_id="BG-07";
        display_start("BG-07");
        begin
            @(negedge clk);
            set_hour=(7);
            set_min=(8);
            set_sec=(9);
            update_en=1;
            begin
                step;
            end
            @(negedge clk);
            update_en=0;
            begin
                step;
            end
        end
        begin
            display_result("bg_hour", bg_hour, 7, "BG-07 load all fields");
            display_result("bg_min", bg_min, 8, "BG-07 load all fields");
            display_result("bg_sec", bg_sec, 9, "BG-07 load all fields");
            check((bg_hour === (7)) && (bg_min === (8)) && (bg_sec === (9)), "BG-07 load all fields");
        end
        finish_case;
    end
    endtask

    task BG_08;
    begin
        test_case = 8;
        start_case;
        case_id="BG-08";
        display_start("BG-08");
        @(negedge clk);
        update_en=1;
        tick_1hz=1;
        set_hour=7;
        set_min=8;
        set_sec=9;
        begin
            step;
        end
        begin
            display_result("bg_hour", bg_hour, 7, "BG-08 load wins second tick");
            display_result("bg_min", bg_min, 8, "BG-08 load wins second tick");
            display_result("bg_sec", bg_sec, 9, "BG-08 load wins second tick");
            check((bg_hour === (7)) && (bg_min === (8)) && (bg_sec === (9)), "BG-08 load wins second tick");
        end
        finish_case;
    end
    endtask

    task BG_09;
    begin
        test_case = 9;
        start_case;
        case_id="BG-09";
        display_start("BG-09");
        @(negedge clk);
        tick_1hz=0;
        update_en=0;
        // State-independent ticking
        begin
            @(negedge clk);
            set_hour=(12);
            set_min=(34);
            set_sec=(56);
            update_en=1;
            begin
                step;
            end
            @(negedge clk);
            update_en=0;
            begin
                step;
            end
        end
        repeat(3)
        begin
            @(negedge clk);
            tick_1hz=1;
            begin
                step;
            end
            @(negedge clk);
            tick_1hz=0;
            begin
                step;
            end
        end
        begin
            display_result("bg_hour", bg_hour, 12, "BG-09 background continues");
            display_result("bg_min", bg_min, 34, "BG-09 background continues");
            display_result("bg_sec", bg_sec, 59, "BG-09 background continues");
            check((bg_hour === (12)) && (bg_min === (34)) && (bg_sec === (59)), "BG-09 background continues");
        end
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
        errors_before_case=errors;
        checks_before_case=checks;
        pending_case=0;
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
