`timescale 1ns/1ps
// =============================================================================
// tb_timeout_5s_counter - kiem thu khoi timeout theo Spec v6 muc 2.4
//   * tick_1hz dau tien sau khi vao cai dat / sau thao tac phim: xac lap moc
//   * timeout_5s phat tai xung tick_1hz thu 6 (cho 5-6 s)
//   * timeout_5s la xung rong 1 chu ky clk, khong phat lap trong cung phien
//   * phim trung tick_1hz: uu tien khoi dong lai, khong tinh xung do
// Expected lay tu SPEC, khong lay tu RTL.
// =============================================================================
module tb_timeout_5s_counter;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;
    localparam integer PL_TIMEOUT_TICK = 6;   // xung tick_1hz phat timeout

    reg       clk;
    reg       rst_n;
    reg       tick_1hz;
    reg       sel_tick;
    reg       up_tick;
    reg       down_tick;
    reg [1:0] current_state;

    // 2. DUT outputs
    wire      timeout_5s;

    // 2.3. Test control
    integer        test_case;
    reg [8*16-1:0] case_id;
    integer        i;
    integer        k;

    // 2.4. Test statistics
    integer checks;
    integer errors;
    integer errors_before_case;
    integer checks_before_case;
    integer passed_cases;
    integer failed_cases;
    integer pending_cases;
    reg     pending_case;

    // 3. DUT connections
    timeout_5s_counter dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .tick_1hz      (tick_1hz),
        .current_state (current_state),
        .sel_tick      (sel_tick),
        .up_tick       (up_tick),
        .down_tick     (down_tick),
        .timeout_5s    (timeout_5s)
    );

    // 4. Test logic
    initial clk = 0;
    always #P_CLK_HALF clk = ~clk;

    initial begin
        checks        = 0;
        errors        = 0;
        passed_cases  = 0;
        failed_cases  = 0;
        pending_cases = 0;
        test_case     = 0;
        rst_n         = 0;
        tick_1hz      = 0;
        sel_tick      = 0;
        up_tick       = 0;
        down_tick     = 0;
        current_state = 0;
        TO_01;
        TO_02;
        TO_03;
        TO_04;
        TO_05;
        TO_06;
        TO_07;
        TO_08;
        TO_09;
        TO_10;
        TO_11;
        TO_12;
        report_summary;
        $finish;
    end

    // 4.2. Helper tasks
    task step;
    begin
        @(posedge clk);
        #1;
    end
    endtask

    task reset_dut;
    begin
        @(negedge clk);
        rst_n         = 0;
        tick_1hz      = 0;
        sel_tick      = 0;
        up_tick       = 0;
        down_tick     = 0;
        current_state = 0;
        step;
        @(negedge clk);
        rst_n = 1;
        step;
    end
    endtask

    // Vao che do cai dat (SET_HOUR) va cho 1 chu ky
    task enter_edit;
    begin
        @(negedge clk);
        current_state = 2'b01;
        step;
    end
    endtask

    // Cap mot xung tick_1hz rong 1 chu ky; kiem tra timeout_5s ngay sau canh
    // lay mau tick (gia tri dang ky tai canh do).
    task tick_check;
        input        exp_timeout;
        input [8*80-1:0] msg;
    begin
        @(negedge clk);
        tick_1hz = 1;
        step;
        display_result("timeout_5s", timeout_5s, exp_timeout, msg);
        check(timeout_5s === exp_timeout, msg);
        @(negedge clk);
        tick_1hz = 0;
        step;
    end
    endtask

    // Cap n xung tick khong kiem tra
    task ticks;
        input integer n;
    begin
        for (k = 0; k < n; k = k + 1) begin
            @(negedge clk);
            tick_1hz = 1;
            step;
            @(negedge clk);
            tick_1hz = 0;
            step;
        end
    end
    endtask

    // Phat mot xung phim 1 chu ky (mask: [0]=SEL [1]=UP [2]=DOWN), co the kem tick
    task key_pulse;
        input [2:0] mask;
        input       with_tick;
    begin
        @(negedge clk);
        sel_tick  = mask[0];
        up_tick   = mask[1];
        down_tick = mask[2];
        tick_1hz  = with_tick;
        step;
        @(negedge clk);
        sel_tick  = 0;
        up_tick   = 0;
        down_tick = 0;
        tick_1hz  = 0;
    end
    endtask

    // Kiem tra timeout phat dung tai xung thu PL_TIMEOUT_TICK tinh tu moc hien tai
    task expect_timeout_after_full_wait;
        input [8*80-1:0] msg;
    begin
        for (i = 1; i < PL_TIMEOUT_TICK; i = i + 1)
            tick_check(1'b0, msg);
        tick_check(1'b1, msg);
    end
    endtask

    // 4.3. Test cases
    task TO_01;
    begin
        start_case(1, "TO-01");
        reset_dut;
        enter_edit;
        ticks(3);
        @(negedge clk);
        rst_n = 0;
        #1;
        display_result("dut.count", dut.count, 0, "TO-01 async reset");
        display_result("timeout_5s", timeout_5s, 0, "TO-01 async reset");
        check(dut.count === 0 && timeout_5s === 0, "TO-01 async reset");
        @(negedge clk);
        rst_n = 1;
        finish_case;
    end
    endtask

    task TO_02;
    begin
        start_case(2, "TO-02");
        reset_dut;
        for (i = 0; i < 12; i = i + 1) begin
            @(negedge clk);
            tick_1hz = 1;
            step;
            display_result("dut.count", dut.count, 0, "TO-02 no count in NORMAL (tick_1hz)");
            display_result("timeout_5s", timeout_5s, 0, "TO-02 no count in NORMAL (tick_1hz)");
            check(dut.count === 0 && timeout_5s === 0, "TO-02 no count in NORMAL (tick_1hz)");
            @(negedge clk);
            tick_1hz = 0;
            step;
        end
        finish_case;
    end
    endtask

    task TO_03;
    begin
        start_case(3, "TO-03");
        reset_dut;
        enter_edit;
        // tick 1 = moc; tick 2..5 chua het; tick 6 = timeout (5-6 s)
        expect_timeout_after_full_wait("TO-03 timeout at 6th tick_1hz");
        finish_case;
    end
    endtask

    task TO_04;
    begin
        start_case(4, "TO-04");
        reset_dut;
        enter_edit;
        ticks(4);
        key_pulse(3'b001, 1'b0);
        #1;
        display_result("dut.count", dut.count, 0, "TO-04 SEL restarts");
        check(dut.count === 0 && timeout_5s === 0, "TO-04 SEL restarts");
        expect_timeout_after_full_wait("TO-04 full wait after SEL");
        finish_case;
    end
    endtask

    task TO_05;
    begin
        start_case(5, "TO-05");
        reset_dut;
        enter_edit;
        ticks(4);
        key_pulse(3'b010, 1'b0);
        #1;
        display_result("dut.count", dut.count, 0, "TO-05 UP restarts");
        check(dut.count === 0 && timeout_5s === 0, "TO-05 UP restarts");
        ticks(4);
        key_pulse(3'b100, 1'b0);
        #1;
        display_result("dut.count", dut.count, 0, "TO-05 DOWN restarts");
        check(dut.count === 0 && timeout_5s === 0, "TO-05 DOWN restarts");
        expect_timeout_after_full_wait("TO-05 full wait after DOWN");
        finish_case;
    end
    endtask

    // Spec: thao tac trung tick het han -> uu tien khoi dong lai, khong phat timeout
    task TO_06;
    begin
        start_case(6, "TO-06");
        for (i = 0; i < 3; i = i + 1) begin
            reset_dut;
            enter_edit;
            ticks(PL_TIMEOUT_TICK - 1);
            key_pulse((i == 0) ? 3'b001 : (i == 1) ? 3'b010 : 3'b100, 1'b1);
            #1;
            display_result("timeout_5s", timeout_5s, 0, "TO-06 key wins coincident expiry tick");
            display_result("dut.count", dut.count, 0, "TO-06 key wins coincident expiry tick");
            check(timeout_5s === 0 && dut.count === 0, "TO-06 key wins coincident expiry tick");
            expect_timeout_after_full_wait("TO-06 new full wait after key");
        end
        finish_case;
    end
    endtask

    // Spec: timeout_5s la xung rong 1 chu ky clk
    task TO_07;
    begin
        start_case(7, "TO-07");
        reset_dut;
        enter_edit;
        expect_timeout_after_full_wait("TO-07 reach timeout");
        // tick_check da di them 1 chu ky sau canh phat -> timeout_5s phai ve 0
        display_result("timeout_5s", timeout_5s, 0, "TO-07 pulse width = 1 clk");
        check(timeout_5s === 0, "TO-07 pulse width = 1 clk");
        repeat (8) begin
            step;
            check(timeout_5s === 0, "TO-07 stays low without tick");
        end
        finish_case;
    end
    endtask

    task TO_08;
    begin
        start_case(8, "TO-08");
        reset_dut;
        enter_edit;
        ticks(3);
        repeat (12) begin
            step;
            display_result("dut.count", dut.count, 3, "TO-08 hold without tick_1hz");
            check(dut.count === 3 && timeout_5s === 0, "TO-08 hold without tick_1hz");
        end
        finish_case;
    end
    endtask

    // Spec: het han -> phat mot xung, khong phat lap cho cung phien
    task TO_09;
    begin
        start_case(9, "TO-09");
        reset_dut;
        enter_edit;
        expect_timeout_after_full_wait("TO-09 first timeout");
        // Giu nguyen che do cai dat (muc khoi), khong co phim
        for (i = 0; i < 2 * PL_TIMEOUT_TICK; i = i + 1)
            tick_check(1'b0, "TO-09 no repeated timeout in same session");
        // Thao tac phim -> phien dem moi -> duoc phep phat lai
        key_pulse(3'b010, 1'b0);
        expect_timeout_after_full_wait("TO-09 re-armed by key");
        finish_case;
    end
    endtask

    // Spec v6 2.7.2: UP va DOWN cung luc van khoi dong lai timeout
    task TO_10;
    begin
        start_case(10, "TO-10");
        reset_dut;
        enter_edit;
        ticks(4);
        key_pulse(3'b110, 1'b0);
        #1;
        display_result("dut.count", dut.count, 0, "TO-10 UP+DOWN restarts");
        check(dut.count === 0 && timeout_5s === 0, "TO-10 UP+DOWN restarts");
        expect_timeout_after_full_wait("TO-10 full wait after UP+DOWN");
        finish_case;
    end
    endtask

    // Phim trung tick thuong (chua het han): khoi dong lai, khong tinh tick do
    task TO_11;
    begin
        start_case(11, "TO-11");
        reset_dut;
        enter_edit;
        ticks(3);
        key_pulse(3'b001, 1'b1);
        #1;
        display_result("dut.count", dut.count, 0, "TO-11 key+tick does not count tick");
        check(dut.count === 0 && timeout_5s === 0, "TO-11 key+tick does not count tick");
        expect_timeout_after_full_wait("TO-11 full wait after key+tick");
        finish_case;
    end
    endtask

    // Tro ve NORMAL giua chung xoa bo dem; vao lai bat dau khoang cho moi
    task TO_12;
    begin
        start_case(12, "TO-12");
        reset_dut;
        enter_edit;
        ticks(4);
        @(negedge clk);
        current_state = 2'b00;
        step;
        display_result("dut.count", dut.count, 0, "TO-12 NORMAL clears count");
        check(dut.count === 0 && timeout_5s === 0, "TO-12 NORMAL clears count");
        enter_edit;
        expect_timeout_after_full_wait("TO-12 re-enter starts new wait");
        finish_case;
    end
    endtask

    // 4.4. Checks and reporting
    task start_case;
        input integer      number;
        input [8*16-1:0]   id;
    begin
        test_case          = number;
        case_id            = id;
        errors_before_case = errors;
        checks_before_case = checks;
        pending_case       = 0;
        $display("START %0s time=%0t", case_id, $time);
    end
    endtask

    task check;
        input            condition;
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
        #3;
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

    initial begin
        #(1000000.0 * 2.0 * P_CLK_HALF);
        $display("FAIL: simulation watchdog");
        $finish;
    end

endmodule
