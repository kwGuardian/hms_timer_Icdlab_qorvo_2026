`timescale 1ns/1ps
module tb_button_top;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;
    parameter P_TICK_CYCLES = 4;
    parameter P_DEBOUNCE_COUNT = 10;
    parameter P_DOUBLE_CLICK_COUNT = 300;
    parameter P_SETTLE_CYCLES = (P_DEBOUNCE_COUNT + 3) * P_TICK_CYCLES + 8;

    reg clk;
    reg rst_n;
    reg tick_1khz;
    integer tick_count;
    reg [1:0] current_state;
    reg sel_in;
    reg up_in;
    reg down_in;

    // 2. Test variables
    // 2.1. DUT outputs
    wire sel_tick;
    wire sel_double_tick;
    wire up_tick;
    wire down_tick;

    // 2.2. Observed events
    integer sel_count;
    integer up_count;
    integer down_count;
    integer double_count;
    reg previous_sel_tick;
    reg previous_up_tick;
    reg previous_down_tick;
    reg previous_double_tick;
    time up_tick_time;
    time down_tick_time;

    // 2.3. Test control
    integer test_case;
    integer channel;
    integer i;
    integer state_value;
    reg [8*16-1:0] case_id;
    // 2.4. Test statistics
    integer checks;
    integer errors;
    integer checks_before_case;
    integer errors_before_case;
    integer passed_cases;
    integer failed_cases;
    integer pending_cases;
    reg pending_case;

    // 3. DUT connections
    button_conditioning_unit #(
        .P_DEBOUNCE_COUNT     (P_DEBOUNCE_COUNT),
        .P_DOUBLE_CLICK_COUNT (P_DOUBLE_CLICK_COUNT)
    ) dut (
        .clk             (clk),
        .rst_n           (rst_n),
        .tick_1khz       (tick_1khz),
        .current_state   (current_state),
        .sel_in          (sel_in),
        .up_in           (up_in),
        .down_in         (down_in),
        .sel_tick        (sel_tick),
        .sel_double_tick (sel_double_tick),
        .up_tick         (up_tick),
        .down_tick       (down_tick)
    );

    // 4. Test logic
    // 4.1. Clock and sequence
    initial
    begin
        clk = 0;
    end
    always #P_CLK_HALF clk = ~clk;

    initial
    begin
        checks = 0;
        errors = 0;
        passed_cases = 0;
        failed_cases = 0;
        pending_cases = 0;
        checks_before_case = 0;
        errors_before_case = 0;
        pending_case = 0;
        test_case = 0;
        case_id = "INIT";
        channel = 0;
        i = 0;
        state_value = 0;
        rst_n = 0;
        tick_1khz = 0;
        tick_count = 0;
        current_state = 0;
        sel_in = 0;
        up_in = 0;
        down_in = 0;
        sel_count = 0;
        up_count = 0;
        down_count = 0;
        double_count = 0;
        previous_sel_tick = 0;
        previous_up_tick = 0;
        previous_down_tick = 0;
        previous_double_tick = 0;
        up_tick_time = 0;
        down_tick_time = 0;
        BTN_01;
        BTN_02;
        BTN_03;
        report_summary;
        $finish;
    end

    // Sample tick
    always @(negedge clk) begin
        if (!rst_n) begin
            tick_count = 0;
            tick_1khz = 0;
        end
        else if (tick_count == P_TICK_CYCLES - 1) begin
            tick_count = 0;
            tick_1khz = 1;
        end
        else begin
            tick_count = tick_count + 1;
            tick_1khz = 0;
        end
    end

    // 4.2. Stimulus tasks
    task step;
    begin
        @(posedge clk);
        #2;
    end
    endtask

    task reset_dut;
    begin
        @(negedge clk);
        rst_n = 0;
        sel_in = 0;
        up_in = 0;
        down_in = 0;
        current_state = 0;
        repeat (2) step;
        check_outputs(0, 0, 0, 0);
        @(negedge clk);
        rst_n = 1;
        repeat (3) step;
    end
    endtask

    task hold_inputs;
        input sel_value;
        input up_value;
        input down_value;
        input integer cycles;
    begin
        @(negedge clk);
        sel_in = sel_value;
        up_in = up_value;
        down_in = down_value;
        repeat (cycles) step;
    end
    endtask

    // 4.3. Test cases
    task BTN_01;
    begin
        start_case(1, "BTN-01");
        channel = 0;
        // Button bounce
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            repeat (3) begin
                hold_inputs(channel == 0, channel == 1, channel == 2, 2 * P_TICK_CYCLES);
                hold_inputs(0, 0, 0, 2 * P_TICK_CYCLES);
                check_counts(0, 0, 0, 0);
            end
            hold_inputs(channel == 0, channel == 1, channel == 2, P_SETTLE_CYCLES);
            check_counts(channel == 0, channel == 1, channel == 2, 0);
            hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
            check_counts(channel == 0, channel == 1, channel == 2, 0);
        end

        // SEL double
        reset_dut;
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(1, 0, 0, 0);
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(2, 0, 0, 1);
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        check_counts(2, 0, 0, 1);

        // Long hold
        reset_dut;
        hold_inputs(1, 1, 1, P_SETTLE_CYCLES);
        check_counts(1, 1, 1, 0);
        hold_inputs(1, 1, 1, (P_DOUBLE_CLICK_COUNT + 2) * P_TICK_CYCLES);
        check_counts(1, 1, 1, 0);
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        check_counts(1, 1, 1, 0);

        // SEL timeout
        reset_dut;
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(1, 0, 0, 0);
        hold_inputs(0, 0, 0, (P_DOUBLE_CLICK_COUNT + 2) * P_TICK_CYCLES + P_SETTLE_CYCLES);
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(2, 0, 0, 0);

        // Edit states
        for (state_value = 1; state_value <= 3; state_value = state_value + 1) begin
            reset_dut;
            @(negedge clk);
            current_state = state_value;
            hold_inputs(1, 1, 1, P_SETTLE_CYCLES);
            check_counts(1, 1, 1, 0);
            hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
            hold_inputs(1, 1, 1, P_SETTLE_CYCLES);
            check_counts(2, 2, 2, 0);
        end

        // Async reset
        reset_dut;
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(1, 0, 0, 0);
        @(negedge clk);
        #(P_CLK_HALF/2);
        rst_n = 0;
        #1;
        check_outputs(0, 0, 0, 0);
        sel_in = 0;
        up_in = 0;
        down_in = 0;
        repeat (2) step;
        @(negedge clk);
        rst_n = 1;
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        check_counts(0, 0, 0, 0);
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(1, 0, 0, 0);
        finish_case;
    end
    endtask

    task BTN_02;
    begin
        start_case(2, "BTN-02");
        channel = 0;
        // Short release
        reset_dut;
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(1, 0, 0, 0);
        hold_inputs(0, 0, 0, 2 * P_TICK_CYCLES);
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(1, 0, 0, 0);
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        hold_inputs(1, 0, 0, P_SETTLE_CYCLES);
        check_counts(2, 0, 0, 1);
        finish_case;
    end
    endtask

    task BTN_03;
    begin
        start_case(3, "BTN-03");
        channel = 0;
        // UP/DOWN overlap
        reset_dut;
        hold_inputs(0, 1, 1, P_SETTLE_CYCLES);
        check_counts(0, 1, 1, 0);
        check_value(up_tick_time == down_tick_time, 1, "Simultaneous UP/DOWN ticks", "up_tick_time == down_tick_time");
        display_up_down_time;
        hold_inputs(0, 1, 0, P_SETTLE_CYCLES);
        hold_inputs(0, 1, 1, P_SETTLE_CYCLES);
        check_counts(0, 1, 2, 0);
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        check_counts(0, 1, 2, 0);

        // All buttons
        reset_dut;
        hold_inputs(1, 1, 1, P_SETTLE_CYCLES);
        check_counts(1, 1, 1, 0);
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        hold_inputs(1, 1, 1, P_SETTLE_CYCLES);
        check_counts(2, 2, 2, 1);
        hold_inputs(0, 0, 0, P_SETTLE_CYCLES);
        check_counts(2, 2, 2, 1);
        finish_case;
    end
    endtask

    // 4.4. Output checks
    always @(posedge clk) begin
        #1;
        if (!rst_n) begin
            sel_count = 0;
            up_count = 0;
            down_count = 0;
            double_count = 0;
            previous_sel_tick = 0;
            previous_up_tick = 0;
            previous_down_tick = 0;
            previous_double_tick = 0;
            up_tick_time = 0;
            down_tick_time = 0;
        end
        else begin
            check_value((^{sel_tick, up_tick, down_tick, sel_double_tick}) !== 1'bx, 1, "Known outputs", "(^{sel_tick, up_tick, down_tick, sel_double_tick}) !== 1'bx");
            if (previous_sel_tick) check_value(sel_tick, 0, "SEL pulse width", "sel_tick");
            if (previous_up_tick) check_value(up_tick, 0, "UP pulse width", "up_tick");
            if (previous_down_tick) check_value(down_tick, 0, "DOWN pulse width", "down_tick");
            if (previous_double_tick) check_value(sel_double_tick, 0, "Double pulse width", "sel_double_tick");
            if (sel_tick === 1'b1) sel_count = sel_count + 1;
            if (up_tick === 1'b1) begin
                up_count = up_count + 1;
                up_tick_time = $time;
            end
            if (down_tick === 1'b1) begin
                down_count = down_count + 1;
                down_tick_time = $time;
            end
            if (sel_double_tick === 1'b1) begin
                double_count = double_count + 1;
                check_value(previous_sel_tick, 1, "Double follows SEL tick", "sel_tick previous_cycle");
                check_value(current_state, 0, "Double only in NORMAL", "current_state");
            end
            previous_sel_tick = sel_tick;
            previous_up_tick = up_tick;
            previous_down_tick = down_tick;
            previous_double_tick = sel_double_tick;
        end
    end

    // 4.5. Case checks
    task start_case;
        input integer number;
        input [8*16-1:0] id;
    begin
        test_case = number;
        case_id = id;
        checks_before_case = checks;
        errors_before_case = errors;
        pending_case = 0;
        display_start;
    end
    endtask

    task finish_case;
    begin
        if (errors != errors_before_case) begin
            failed_cases = failed_cases + 1;
            display_case_fail;
        end
        else if (pending_case) begin
            pending_cases = pending_cases + 1;
            display_case_pending;
        end
        else if (checks == checks_before_case) begin
            errors = errors + 1;
            failed_cases = failed_cases + 1;
            display_case_empty;
        end
        else begin
            passed_cases = passed_cases + 1;
            display_case_pass;
        end
    end
    endtask

    task check_value;
        input [31:0] actual;
        input [31:0] expected;
        input [8*120-1:0] message;
        input [8*160-1:0] signal_name;
    begin
        checks = checks + 1;
        display_result(signal_name, actual, expected, message);
        if (actual !== expected) begin
            errors = errors + 1;
            display_fail(actual, expected, message);
        end
    end
    endtask

    task check_counts;
        input [31:0] expected_sel;
        input [31:0] expected_up;
        input [31:0] expected_down;
        input [31:0] expected_double;
    begin
        check_value(sel_count, expected_sel, "sel_count", "sel_tick pulse_count");
        check_value(up_count, expected_up, "up_count", "up_tick pulse_count");
        check_value(down_count, expected_down, "down_count", "down_tick pulse_count");
        check_value(double_count, expected_double, "double_count", "sel_double_tick pulse_count");
    end
    endtask

    task check_outputs;
        input [31:0] expected_sel;
        input [31:0] expected_up;
        input [31:0] expected_down;
        input [31:0] expected_double;
    begin
        check_value(sel_tick, expected_sel, "sel_tick", "sel_tick");
        check_value(up_tick, expected_up, "up_tick", "up_tick");
        check_value(down_tick, expected_down, "down_tick", "down_tick");
        check_value(sel_double_tick, expected_double, "sel_double_tick", "sel_double_tick");
    end
    endtask

    // Watchdog
    initial
    begin
        #(2.0 * P_CLK_HALF *
          (100.0 * P_SETTLE_CYCLES +
           10.0 * P_DOUBLE_CLICK_COUNT * P_TICK_CYCLES + 10000.0));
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
    begin
        $display("START %0s time=%0t", case_id, $time);
    end
    endtask

    task display_channel;
    begin
        case (channel)
            0: $display("CHANNEL %0s SEL", case_id);
            1: $display("CHANNEL %0s UP", case_id);
            2: $display("CHANNEL %0s DOWN", case_id);
        endcase
    end
    endtask

    task display_fail;
        input [31:0] actual;
        input [31:0] expected;
        input [8*120-1:0] message;
    begin
        $display("FAIL %0s channel=%0d time=%0t: %0s expected=%0d actual=%0d",
                 case_id, channel, $time, message, expected, actual);
    end
    endtask

    task display_case_fail;
    begin
        $display("CASE_RESULT %0s FAIL checks=%0d errors=%0d", case_id, checks-checks_before_case, errors-errors_before_case);
    end
    endtask

    task display_case_pending;
    begin
        $display("CASE_RESULT %0s NEEDS_DECISION checks=%0d", case_id, checks-checks_before_case);
    end
    endtask

    task display_case_empty;
    begin
        $display("CASE_RESULT %0s FAIL: no checks executed", case_id);
    end
    endtask

    task display_case_pass;
    begin
        $display("CASE_RESULT %0s PASS checks=%0d", case_id, checks-checks_before_case);
    end
    endtask

    task report_summary;
    begin
        $display("CASES passed=%0d failed=%0d pending=%0d", passed_cases, failed_cases, pending_cases);
        $display("SUMMARY checks=%0d errors=%0d", checks, errors);
    end
    endtask

    task display_watchdog;
    begin
        $display("FAIL: simulation watchdog");
    end
    endtask

    task display_up_down_time;
    begin
        $display("OBSERVED BTN-03 up_tick_time=%0t down_tick_time=%0t", up_tick_time, down_tick_time);
    end
    endtask

endmodule
