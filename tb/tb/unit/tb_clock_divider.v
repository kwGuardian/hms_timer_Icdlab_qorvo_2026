`timescale 1ns/1ps
module tb_clock_divider;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;
    // Clock: 1 MHz
    parameter P_DIV_1KHZ = 4;
    parameter P_DIV_1HZ = 3;
    // Cascaded divider assumption
    parameter P_1HZ_CYCLES = P_DIV_1KHZ * P_DIV_1HZ;

    reg clk;
    reg rst_n;

    // 2. Test variables
    // 2.1. DUT outputs
    wire tick_1khz;
    wire tick_1hz;

    // 2.2. Reference values
    integer ref_count_1khz;
    integer ref_count_1hz;
    reg expected_1khz;
    reg expected_1hz;
    reg previous_1khz;
    reg previous_1hz;

    // 2.3. Test control
    integer test_case;
    integer k;

    // 2.4. Test statistics
    integer checks;
    integer errors;

    // 3. DUT connections
    clock_divider #(
        .P_DIV_1KHZ (P_DIV_1KHZ),
        .P_DIV_1HZ  (P_DIV_1HZ)
    ) dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1khz (tick_1khz),
        .tick_1hz  (tick_1hz)
    );

    // 3b. CLK-06: instance thu hai voi CAU HINH SAN PHAM 1000 x 1000
    //     (cac TB khac dung tham so thu nho; debounce 10 / cua so 300 da duoc
    //      tb_button dung gia tri that, nen chi con bo chia tan can kiem o day)
    localparam integer PL_REAL_1KHZ = 1000;
    localparam integer PL_REAL_1HZ  = 1000;

    wire tick_1khz_real;
    wire tick_1hz_real;

    clock_divider #(
        .P_DIV_1KHZ (PL_REAL_1KHZ),
        .P_DIV_1HZ  (PL_REAL_1HZ)
    ) dut_real (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1khz (tick_1khz_real),
        .tick_1hz  (tick_1hz_real)
    );

    reg     real_on;            // 1: dang chay CLK-06 (tat monitor in tung chu ky cua CLK-01..05)
    integer rc;                 // so chu ky tu khi nha reset
    integer last_k, last_h;     // chu ky cua tick_1khz / tick_1hz truoc
    integer n_k, n_h;           // so xung dem duoc
    integer max_c1k, max_c1h;   // gia tri lon nhat cua bo dem
    integer err_before, chk_before;
    reg     pk, ph;             // gia tri tick chu ky truoc (kiem do rong)

    initial real_on = 1'b0;

    always @(posedge clk) begin
        if (real_on) begin
            #1;
            rc = rc + 1;
            if (dut_real.count_1khz > max_c1k) max_c1k = dut_real.count_1khz;
            if (dut_real.count_1hz  > max_c1h) max_c1h = dut_real.count_1hz;
            if (tick_1khz_real) begin
                checks = checks + 1;
                if (rc - last_k != PL_REAL_1KHZ) begin
                    errors = errors + 1;
                    $display("FAIL CLK-06 time=%0t: chu ky tick_1khz = %0d (can %0d)", $time, rc - last_k, PL_REAL_1KHZ);
                end
                last_k = rc;
                n_k = n_k + 1;
            end
            if (tick_1hz_real) begin
                checks = checks + 1;
                if (rc - last_h != PL_REAL_1KHZ * PL_REAL_1HZ || !tick_1khz_real) begin
                    errors = errors + 1;
                    $display("FAIL CLK-06 time=%0t: tick_1hz chu ky %0d (can %0d) hoac khong trung tick_1khz",
                             $time, rc - last_h, PL_REAL_1KHZ * PL_REAL_1HZ);
                end
                last_h = rc;
                n_h = n_h + 1;
            end
            if ((pk && tick_1khz_real) || (ph && tick_1hz_real)) begin
                errors = errors + 1;
                $display("FAIL CLK-06 time=%0t: xung rong hon 1 chu ky", $time);
            end
            pk = tick_1khz_real;
            ph = tick_1hz_real;
        end
    end

    // 4. Test logic
    // 4.1. Clock and sequence
    // Clock generation
    initial begin
        clk = 0;
    end

    always #P_CLK_HALF clk = ~clk;

    initial begin
        checks = 0;
        errors = 0;
        test_case = 0;
        rst_n = 0;
        // Initial reset
        wait_cycles(2);
        rst_n = 1;
        CLK_01;
        CLK_02;
        CLK_03;
        CLK_04;
        CLK_05;
        CLK_06;
        test_case = 7;
        report_summary;
        $finish;
    end

    // 4.2. Clock tasks
    // Test sequence
    task wait_cycles;
        input integer cycles;
    begin
        for (k = 0; k < cycles; k = k + 1)
            @(negedge clk);
    end
    endtask

    // 4.3. Test cases
    task CLK_01;
    begin
        test_case = 1;
        start_case;
        display_info_01;
        wait_cycles(7);
        rst_n = 0;
        #1;
        check_output_01;
        @(negedge clk);
        rst_n = 1;
    end
    endtask

    task CLK_02;
    begin
        test_case = 2;
        start_case;
        display_info_02;
        wait_cycles(6 * P_DIV_1KHZ + 1);
    end
    endtask

    task CLK_03;
    begin
        test_case = 3;
        start_case;
        display_info_03;
        wait_cycles(3 * P_1HZ_CYCLES + 1);
    end
    endtask

    task CLK_04;
    begin
        test_case = 4;
        start_case;
        display_info_04;
        wait_cycles(3 * P_1HZ_CYCLES + 1);
    end
    endtask

    task CLK_05;
    begin
        test_case = 5;
        start_case;
        display_info_05;
        wait_cycles(3);
        rst_n = 0;
        #1;
        check_output_02;
        @(negedge clk);
        rst_n = 1;
        wait_cycles(2 * P_1HZ_CYCLES + 1);
    end
    endtask

    // CLK-06: cau hinh san pham 1000 x 1000, chay 2 giay (2 000 000 chu ky)
    task CLK_06;
    begin
        test_case = 6;
        start_case;
        $display("CLK-06: PRODUCT CONFIG %0d x %0d", PL_REAL_1KHZ, PL_REAL_1HZ);
        err_before = errors;
        chk_before = checks;
        @(negedge clk);
        rst_n = 0;
        #1;
        checks = checks + 1;
        if (dut_real.count_1khz !== 0 || dut_real.count_1hz !== 0 ||
            tick_1khz_real !== 1'b0 || tick_1hz_real !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL CLK-06: reset");
        end
        rc = 0; last_k = 0; last_h = 0; n_k = 0; n_h = 0;
        max_c1k = 0; max_c1h = 0; pk = 0; ph = 0;
        @(negedge clk);
        rst_n   = 1;
        real_on = 1'b1;          // bat dau dem chu ky SAU khi nha reset
        wait_cycles(2 * PL_REAL_1KHZ * PL_REAL_1HZ + 50);
        real_on = 1'b0;
        $display("ACTUAL CLK-06: tick_1khz=%0d xung, tick_1hz=%0d xung, max count_1khz=%0d, max count_1hz=%0d",
                 n_k, n_h, max_c1k, max_c1h);
        checks = checks + 1;
        if (n_k != 2 * PL_REAL_1HZ || n_h != 2 || max_c1k != PL_REAL_1KHZ - 1 || max_c1h != PL_REAL_1HZ - 1) begin
            errors = errors + 1;
            $display("FAIL CLK-06: so xung / gia tri dem toi da sai");
        end
        if (errors == err_before)
            $display("CASE_RESULT CLK-06 PASS checks=%0d", checks - chk_before);
        else
            $display("CASE_RESULT CLK-06 FAIL checks=%0d errors=%0d", checks - chk_before, errors - err_before);
    end
    endtask

    // 4.4. Checks and monitors
    // Reference counters
    // Keep counters between cases
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ref_count_1khz = 0;
            ref_count_1hz  = 0;
            expected_1khz = 0;
            expected_1hz  = 0;
            previous_1khz = 0;
            previous_1hz  = 0;
        end
        else if (!real_on) begin
            // Expected tick_1khz
            if (ref_count_1khz == P_DIV_1KHZ - 1) begin
                ref_count_1khz = 0;
                expected_1khz = 1;
            end
            else begin
                ref_count_1khz = ref_count_1khz + 1;
                expected_1khz = 0;
            end
            // Expected tick_1hz
            if (ref_count_1hz == P_1HZ_CYCLES - 1) begin
                ref_count_1hz = 0;
                expected_1hz = 1;
            end
            else begin
                ref_count_1hz = ref_count_1hz + 1;
                expected_1hz = 0;
            end
            // NBA settling
            #1;
            display_actual;
            checks = checks + 1;
            if (tick_1khz !== expected_1khz) begin
                errors = errors + 1;
                display_fail_01;
            end
            checks = checks + 1;
            if (tick_1hz !== expected_1hz) begin
                errors = errors + 1;
                display_fail_02;
            end
            // Pulse width check
            if ((P_DIV_1KHZ > 1) &&
                (previous_1khz === 1'b1)) begin
                checks = checks + 1;
                if (tick_1khz !== 1'b0) begin
                    errors = errors + 1;
                    display_fail_03;
                end
            end
            if ((P_1HZ_CYCLES > 1) &&
                (previous_1hz === 1'b1)) begin
                checks = checks + 1;
                if (tick_1hz !== 1'b0) begin
                    errors = errors + 1;
                    display_fail_04;
                end
            end
            previous_1khz = tick_1khz;
            previous_1hz  = tick_1hz;
        end
    end

    task start_case;
    begin
        display_info_06;
    end
    endtask

    // Scaled watchdog
    initial begin
        #(2.0 * P_CLK_HALF *
          (100 + 10.0 * P_DIV_1KHZ + 10.0 * P_1HZ_CYCLES +
           2.2 * PL_REAL_1KHZ * PL_REAL_1HZ));               // + thoi gian CLK-06
        display_timeout;
        $finish;
    end

    task check_output_01;
    begin
        display_reset_actual;
        checks = checks + 1;
        if ((dut.count_1khz !== 0) ||
            (dut.count_1hz  !== 0) ||
            (tick_1khz !== 1'b0) ||
            (tick_1hz  !== 1'b0)) begin
            errors = errors + 1;
            display_fail_06;
        end
    end
    endtask

    task check_output_02;
    begin
        display_reset_actual;
        checks = checks + 1;
        if ((dut.count_1khz !== 0) ||
            (dut.count_1hz  !== 0) ||
            (tick_1khz !== 1'b0) ||
            (tick_1hz  !== 1'b0)) begin
            errors = errors + 1;
            display_fail_07;
        end
    end
    endtask

    // 5. Log output
    task display_actual;
    begin
        $display("ACTUAL CLK-%02d time=%0t: tick_1khz actual=%b expected=%b | tick_1hz actual=%b expected=%b count_1khz=%0d count_1hz=%0d", test_case, $time, tick_1khz, expected_1khz, tick_1hz, expected_1hz, dut.count_1khz, dut.count_1hz);
    end
    endtask

    task display_reset_actual;
    begin
        $display("ACTUAL CLK-%02d time=%0t reset: count_1khz=%0d count_1hz=%0d tick_1khz=%b tick_1hz=%b expected_all=0", test_case, $time, dut.count_1khz, dut.count_1hz, tick_1khz, tick_1hz);
    end
    endtask

    task report_summary;
    begin
        $display("SUMMARY: checks=%0d errors=%0d", checks, errors);
        if (errors == 0)
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");
    end
    endtask

    task display_info_01;
    begin
        $display("CLK-01: ASYNCHRONOUS RESET");
    end
    endtask

    task display_info_02;
    begin
        $display("CLK-02: TICK_1KHZ PERIOD");
    end
    endtask

    task display_info_03;
    begin
        $display("CLK-03: TICK_1HZ PERIOD");
    end
    endtask

    task display_info_04;
    begin
        $display("CLK-04: ONE-CLOCK PULSE");
    end
    endtask

    task display_info_05;
    begin
        $display("CLK-05: RESTART AFTER RESET");
    end
    endtask

    task display_fail_01;
    begin
        $display(
                        "FAIL case=%0d time=%0t: tick_1khz=%b expected=%b",
                        test_case, $time, tick_1khz, expected_1khz
                    );
    end
    endtask

    task display_fail_02;
    begin
        $display(
                        "FAIL case=%0d time=%0t: tick_1hz=%b expected=%b",
                        test_case, $time, tick_1hz, expected_1hz
                    );
    end
    endtask

    task display_fail_03;
    begin
        $display(
                            "FAIL case=%0d time=%0t: tick_1khz too long",
                            test_case, $time
                        );
    end
    endtask

    task display_fail_04;
    begin
        $display(
                            "FAIL case=%0d time=%0t: tick_1hz too long",
                            test_case, $time
                        );
    end
    endtask

    task display_info_06;
    begin
        $display(
                    "START case=%0d time=%0t ref_count=%0d,%0d",
                    test_case, $time,
                    ref_count_1khz, ref_count_1hz
                );
    end
    endtask

    task display_timeout;
    begin
        $display("FAIL: simulation timeout");
    end
    endtask

    task display_fail_06;
    begin
        $display("FAIL CLK-01: reset");
    end
    endtask

    task display_fail_07;
    begin
        $display("FAIL CLK-05: reset");
    end
    endtask

endmodule
