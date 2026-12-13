`timescale 1ns/1ps
module tb_button;

    // 1. Stimulus
    parameter P_CLK_HALF = 500;
    parameter P_DEBOUNCE_COUNT = 10;
    parameter P_DOUBLE_CLICK_COUNT = 300;
    // Spec v6 bang control Double-Click: het han uu tien -> sel_double_tick = 0
    parameter P_DOUBLE_AT_EXPIRY = 0;

    reg clk;
    reg rst_n;
    reg tick_1khz;
    reg [1:0] current_state;

    // 2FF inputs
    reg sel_in;
    reg up_in;
    reg down_in;

    // Debounce inputs
    reg db_sel_sync;
    reg db_up_sync;
    reg db_down_sync;

    // Edge inputs
    reg edge_sel_db;
    reg edge_up_db;
    reg edge_down_db;

    // Double-click input
    reg dc_sel_tick;

    // 2. DUT outputs
    wire sel_sync;
    wire up_sync;
    wire down_sync;
    wire sel_db;
    wire up_db;
    wire down_db;
    wire sel_tick;
    wire up_tick;
    wire down_tick;
    wire sel_double_tick;

    // Test control and statistics

    integer test_case;
    integer channel;
    integer i;
    integer state_value;
    reg [8*16-1:0] case_id;
    integer checks;
    integer errors;
    integer checks_before_case;
    integer errors_before_case;
    integer passed_cases;
    integer failed_cases;
    integer pending_cases;
    reg pending_case;

    // 3. DUT connections
    button_synchronizer syn_sel_dut (
        .clk(clk),
        .rst_n(rst_n),
        .button_in(sel_in),
        .button_sync(sel_sync)
    );

    button_synchronizer syn_up_dut (
        .clk(clk),
        .rst_n(rst_n),
        .button_in(up_in),
        .button_sync(up_sync)
    );

    button_synchronizer syn_down_dut (
        .clk(clk),
        .rst_n(rst_n),
        .button_in(down_in),
        .button_sync(down_sync)
    );

    debounce_filter #(
        .P_DEBOUNCE_COUNT(P_DEBOUNCE_COUNT)
    ) db_sel_dut (
        .clk(clk),
        .rst_n(rst_n),
        .tick_1khz(tick_1khz),
        .button_sync(db_sel_sync),
        .button_db(sel_db)
    );

    debounce_filter #(
        .P_DEBOUNCE_COUNT(P_DEBOUNCE_COUNT)
    ) db_up_dut (
        .clk(clk),
        .rst_n(rst_n),
        .tick_1khz(tick_1khz),
        .button_sync(db_up_sync),
        .button_db(up_db)
    );

    debounce_filter #(
        .P_DEBOUNCE_COUNT(P_DEBOUNCE_COUNT)
    ) db_down_dut (
        .clk(clk),
        .rst_n(rst_n),
        .tick_1khz(tick_1khz),
        .button_sync(db_down_sync),
        .button_db(down_db)
    );

    edge_detector edge_sel_dut (
        .clk(clk),
        .rst_n(rst_n),
        .button_db(edge_sel_db),
        .button_tick(sel_tick)
    );

    edge_detector edge_up_dut (
        .clk(clk),
        .rst_n(rst_n),
        .button_db(edge_up_db),
        .button_tick(up_tick)
    );

    edge_detector edge_down_dut (
        .clk(clk),
        .rst_n(rst_n),
        .button_db(edge_down_db),
        .button_tick(down_tick)
    );

    double_click #(
        .P_DOUBLE_CLICK_COUNT(P_DOUBLE_CLICK_COUNT)
    ) dc_dut (
        .clk(clk),
        .rst_n(rst_n),
        .tick_1khz(tick_1khz),
        .current_state(current_state),
        .sel_tick(dc_sel_tick),
        .sel_double_tick(sel_double_tick)
    );

    // 4. Test logic
    initial clk = 0;
    always #P_CLK_HALF clk = ~clk;

    initial begin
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
        current_state = 0;
        sel_in = 0;
        up_in = 0;
        down_in = 0;
        db_sel_sync = 0;
        db_up_sync = 0;
        db_down_sync = 0;
        edge_sel_db = 0;
        edge_up_db = 0;
        edge_down_db = 0;
        dc_sel_tick = 0;
        SYN_01;
        SYN_02;
        SYN_03;
        SYN_04;
        DB_01;
        DB_02;
        DB_03;
        DB_04;
        DB_05;
        DB_06;
        DB_07;
        DB_08;
        DB_09;
        DB_10;
        EDG_01;
        EDG_02;
        EDG_03;
        EDG_04;
        EDG_05;
        DC_01;
        DC_02;
        DC_03;
        DC_04;
        DC_05;
        DC_06;
        DC_07;
        DC_08;
        DC_09;
        report_summary;
        $finish;
    end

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
        tick_1khz = 0;
        current_state = 0;
        sel_in = 0;
        up_in = 0;
        down_in = 0;
        db_sel_sync = 0;
        db_up_sync = 0;
        db_down_sync = 0;
        edge_sel_db = 0;
        edge_up_db = 0;
        edge_down_db = 0;
        dc_sel_tick = 0;
        step;
        @(negedge clk);
        rst_n = 1;
        step;
    end
    endtask

    task drive_sync;
        input sel_value;
        input up_value;
        input down_value;
    begin
        @(negedge clk);
        sel_in = sel_value;
        up_in = up_value;
        down_in = down_value;
    end
    endtask

    task drive_db;
        input sel_value;
        input up_value;
        input down_value;
    begin
        @(negedge clk);
        db_sel_sync = sel_value;
        db_up_sync = up_value;
        db_down_sync = down_value;
    end
    endtask

    task drive_edge;
        input sel_value;
        input up_value;
        input down_value;
    begin
        @(negedge clk);
        edge_sel_db = sel_value;
        edge_up_db = up_value;
        edge_down_db = down_value;
    end
    endtask

    task tick_step;
    begin
        @(negedge clk);
        tick_1khz = 1;
        step;
        @(negedge clk);
        tick_1khz = 0;
        step;
    end
    endtask

    task click_sel;
    begin
        @(negedge clk);
        dc_sel_tick = 1;
        step;
        @(negedge clk);
        dc_sel_tick = 0;
    end
    endtask

    task SYN_01;
    begin
        start_case(1, "SYN-01");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_sync(channel == 0, channel == 1, channel == 2);
            repeat (3) step;
            @(negedge clk);
            #(P_CLK_HALF/2);
            rst_n = 0;
            #1;
            check_sync_stage(0, 0, 0);
            check_sync(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task SYN_02;
    begin
        start_case(2, "SYN-02");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_sync(channel == 0, channel == 1, channel == 2);
            #2;
            step;
            check_sync_stage(channel == 0, channel == 1, channel == 2);
            check_sync(0, 0, 0);
            step;
            check_sync(channel == 0, channel == 1, channel == 2);
        end
        finish_case;
    end
    endtask

    task SYN_03;
    begin
        start_case(3, "SYN-03");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_sync(channel == 0, channel == 1, channel == 2);
            repeat (3) step;
            check_sync(channel == 0, channel == 1, channel == 2);
            drive_sync(0, 0, 0);
            #2;
            step;
            check_sync_stage(0, 0, 0);
            check_sync(channel == 0, channel == 1, channel == 2);
            step;
            check_sync(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task DB_01;
    begin
        start_case(4, "DB-01");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT/2) tick_step;
            @(negedge clk);
            #(P_CLK_HALF/2);
            rst_n = 0;
            #1;
            check_db(0, 0, 0);
            check_db_count(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task DB_02;
    begin
        start_case(5, "DB-02");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            for (i = 1; i <= P_DEBOUNCE_COUNT; i = i + 1) begin
                tick_step;
                check_db(0, 0, 0);
                check_db_count((channel == 0) ? i : 0, (channel == 1) ? i : 0, (channel == 2) ? i : 0);
            end
            tick_step;
            check_db(channel == 0, channel == 1, channel == 2);
            check_db_count(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task DB_03;
    begin
        start_case(6, "DB-03");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT + 1) tick_step;
            check_db(channel == 0, channel == 1, channel == 2);
            drive_db(0, 0, 0);
            repeat (P_DEBOUNCE_COUNT) begin
                tick_step;
                check_db(channel == 0, channel == 1, channel == 2);
            end
            tick_step;
            check_db(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task DB_04;
    begin
        start_case(7, "DB-04");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            repeat (3) begin
                drive_db(channel == 0, channel == 1, channel == 2);
                repeat (P_DEBOUNCE_COUNT/3) tick_step;
                check_db(0, 0, 0);
                drive_db(0, 0, 0);
                tick_step;
                check_db(0, 0, 0);
            end
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT + 1) tick_step;
            check_db(channel == 0, channel == 1, channel == 2);
        end
        finish_case;
    end
    endtask

    task DB_05;
    begin
        start_case(8, "DB-05");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT + 1) tick_step;
            check_db(channel == 0, channel == 1, channel == 2);
            repeat (3) begin
                drive_db(0, 0, 0);
                repeat (P_DEBOUNCE_COUNT/3) tick_step;
                check_db(channel == 0, channel == 1, channel == 2);
                drive_db(channel == 0, channel == 1, channel == 2);
                tick_step;
                check_db(channel == 0, channel == 1, channel == 2);
            end
            drive_db(0, 0, 0);
            repeat (P_DEBOUNCE_COUNT + 1) tick_step;
            check_db(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task DB_06;
    begin
        start_case(9, "DB-06");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT - 1) tick_step;
            check_db(0, 0, 0);
            drive_db(0, 0, 0);
            repeat (P_DEBOUNCE_COUNT + 2) tick_step;
            check_db(0, 0, 0);
            check_db_count(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task DB_07;
    begin
        start_case(10, "DB-07");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT/2) tick_step;
            check_db_count((channel == 0) ? P_DEBOUNCE_COUNT/2 : 0,
                           (channel == 1) ? P_DEBOUNCE_COUNT/2 : 0,
                           (channel == 2) ? P_DEBOUNCE_COUNT/2 : 0);
            drive_db(0, 0, 0);
            step;
            check_value(tick_1khz, 0, "No sample tick", "tick_1khz");
            check_db_count(0, 0, 0);
            check_db(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task DB_08;
    begin
        start_case(11, "DB-08");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT) tick_step;
            check_db(0, 0, 0);
            check_db_count((channel == 0) ? P_DEBOUNCE_COUNT : 0,
                           (channel == 1) ? P_DEBOUNCE_COUNT : 0,
                           (channel == 2) ? P_DEBOUNCE_COUNT : 0);
            repeat (2) step;
            check_db(0, 0, 0);
            tick_step;
            check_db(channel == 0, channel == 1, channel == 2);
            check_db_count(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task EDG_01;
    begin
        start_case(12, "EDG-01");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_edge(channel == 0, channel == 1, channel == 2);
            step;
            check_edge(channel == 0, channel == 1, channel == 2);
            step;
            check_edge(0, 0, 0);
        end
        finish_case;
    end
    endtask

    task EDG_02;
    begin
        start_case(13, "EDG-02");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_edge(channel == 0, channel == 1, channel == 2);
            step;
            check_edge(channel == 0, channel == 1, channel == 2);
            repeat (20) begin
                step;
                check_edge(0, 0, 0);
            end
        end
        finish_case;
    end
    endtask

    task EDG_03;
    begin
        start_case(14, "EDG-03");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_edge(channel == 0, channel == 1, channel == 2);
            step;
            check_edge(channel == 0, channel == 1, channel == 2);
            step;
            drive_edge(0, 0, 0);
            repeat (3) begin
                step;
                check_edge(0, 0, 0);
            end
        end
        finish_case;
    end
    endtask

    task EDG_04;
    begin
        start_case(15, "EDG-04");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            repeat (3) begin
                drive_edge(channel == 0, channel == 1, channel == 2);
                step;
                check_edge(channel == 0, channel == 1, channel == 2);
                step;
                check_edge(0, 0, 0);
                drive_edge(0, 0, 0);
                step;
                check_edge(0, 0, 0);
            end
        end
        finish_case;
    end
    endtask

    task DC_01;
    begin
        start_case(16, "DC-01");
        channel = 0;
        display_channel;
        reset_dut;
        click_sel;
        check_value(sel_double_tick, 0, "Single SEL click", "sel_double_tick");
        for (i = 0; i < P_DOUBLE_CLICK_COUNT; i = i + 1) begin
            tick_step;
            check_value(sel_double_tick, 0, "No double pulse", "sel_double_tick");
        end
        check_value(dc_dut.value_flag, 0, "Window expired", "dc_dut.value_flag");
        finish_case;
    end
    endtask

    task DC_02;
    begin
        start_case(17, "DC-02");
        channel = 0;
        display_channel;
        reset_dut;
        click_sel;
        check_value(sel_double_tick, 0, "First SEL click", "sel_double_tick");
        repeat (P_DOUBLE_CLICK_COUNT/2) tick_step;
        @(negedge clk);
        dc_sel_tick = 1;
        step;
        check_value(sel_double_tick, 1, "Valid double click", "sel_double_tick");
        @(negedge clk);
        dc_sel_tick = 0;
        step;
        check_value(sel_double_tick, 0, "One-cycle double pulse", "sel_double_tick");
        finish_case;
    end
    endtask

    task DC_03;
    begin
        start_case(18, "DC-03");
        channel = 0;
        display_channel;
        reset_dut;
        click_sel;
        repeat (P_DOUBLE_CLICK_COUNT + 1) tick_step;
        check_value(dc_dut.value_flag, 0, "Expired first click", "dc_dut.value_flag");
        click_sel;
        check_value(sel_double_tick, 0, "Late click is not double", "sel_double_tick");
        check_value(dc_dut.value_flag, 1, "New window", "dc_dut.value_flag");
        finish_case;
    end
    endtask

    task DC_04;
    begin
        start_case(19, "DC-04");
        channel = 0;
        display_channel;
        reset_dut;
        click_sel;
        repeat (P_DOUBLE_CLICK_COUNT - 1) tick_step;
        @(negedge clk);
        tick_1khz = 1;
        dc_sel_tick = 1;
        step;
        if (P_DOUBLE_AT_EXPIRY == -1) begin
            pending_case = 1;
            display_boundary;
        end
        else
            check_value(sel_double_tick, P_DOUBLE_AT_EXPIRY, "Expiry boundary", "sel_double_tick");
        check_value(dc_dut.count, 0, "Boundary clears count", "dc_dut.count");
        // Bang control: het han -> first_flag = 0, khong mo cua so moi
        check_value(dc_dut.value_flag, 0, "Expiry wins: no new window", "dc_dut.value_flag");
        @(negedge clk);
        tick_1khz = 0;
        dc_sel_tick = 0;
        step;
        check_value(sel_double_tick, 0, "Boundary pulse width", "sel_double_tick");
        finish_case;
    end
    endtask

    task DC_05;
    begin
        start_case(20, "DC-05");
        channel = 0;
        display_channel;
        reset_dut;
        // One event from a held button
        click_sel;
        check_value(sel_double_tick, 0, "Held SEL: first event", "sel_double_tick");
        repeat (P_DOUBLE_CLICK_COUNT + 20) begin
            tick_step;
            check_value(sel_double_tick, 0, "Held SEL: no repeat event", "sel_double_tick");
        end
        finish_case;
    end
    endtask

    task DC_06;
    begin
        start_case(21, "DC-06");
        channel = 0;
        display_channel;
        reset_dut;
        for (state_value = 1; state_value <= 3; state_value = state_value + 1) begin
            reset_dut;
            click_sel;
            check_value(dc_dut.value_flag, 1, "Pending first click", "dc_dut.value_flag");
            @(negedge clk);
            current_state = state_value;
            step;
            check_value(dc_dut.value_flag, 0, "Edit clears pending click", "dc_dut.value_flag");
            check_value(dc_dut.count, 0, "Edit clears count", "dc_dut.count");
            click_sel;
            repeat (3) tick_step;
            click_sel;
            check_value(sel_double_tick, 0, "No double in edit mode", "sel_double_tick");
            check_value(dc_dut.value_flag, 0, "No pending click in edit mode", "dc_dut.value_flag");
        end
        finish_case;
    end
    endtask

    // ------------------------------------------------------------------
    // Cac case bo sung theo Spec v6 (review 11/2026)
    // ------------------------------------------------------------------

    // Bang 8: nut dang duoc giu khi giai phong reset -> muc nhan di qua 2 FF
    task SYN_04;
    begin
        start_case(22, "SYN-04");
        channel = 0;
        @(negedge clk);
        rst_n   = 0;
        sel_in  = 1;
        up_in   = 1;
        down_in = 1;
        step;
        check_sync_stage(0, 0, 0);
        check_sync(0, 0, 0);
        @(negedge clk);
        rst_n = 1;
        step;
        check_sync_stage(1, 1, 1);
        check_sync(0, 0, 0);
        step;
        check_sync(1, 1, 1);
        drive_sync(0, 0, 0);
        repeat (3) step;
        finish_case;
    end
    endtask

    // Bang Debounce: dau vao tro lai muc cu dung chu ky du kien xac nhan
    task DB_09;
    begin
        start_case(23, "DB-09");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            reset_dut;
            drive_db(channel == 0, channel == 1, channel == 2);
            repeat (P_DEBOUNCE_COUNT) tick_step;
            check_db_count((channel == 0) ? P_DEBOUNCE_COUNT : 0,
                           (channel == 1) ? P_DEBOUNCE_COUNT : 0,
                           (channel == 2) ? P_DEBOUNCE_COUNT : 0);
            @(negedge clk);
            tick_1khz    = 1;
            db_sel_sync  = 0;
            db_up_sync   = 0;
            db_down_sync = 0;
            step;
            check_db(0, 0, 0);
            check_db_count(0, 0, 0);
            @(negedge clk);
            tick_1khz = 0;
            step;
        end
        finish_case;
    end
    endtask

    // Bang Debounce: dang giu nut khi giai phong reset -> phai xac nhan du thoi gian
    task DB_10;
    begin
        start_case(24, "DB-10");
        for (channel = 0; channel < 3; channel = channel + 1) begin
            display_channel;
            @(negedge clk);
            rst_n        = 0;
            tick_1khz    = 0;
            db_sel_sync  = (channel == 0);
            db_up_sync   = (channel == 1);
            db_down_sync = (channel == 2);
            step;
            check_db(0, 0, 0);
            check_db_count(0, 0, 0);
            @(negedge clk);
            rst_n = 1;
            for (i = 1; i <= P_DEBOUNCE_COUNT; i = i + 1) begin
                tick_step;
                check_db(0, 0, 0);
            end
            tick_step;
            check_db(channel == 0, channel == 1, channel == 2);
        end
        finish_case;
    end
    endtask

    // Bang 15: reset xoa trang thai luu va xung su kien
    task EDG_05;
    begin
        start_case(25, "EDG-05");
        channel = 0;
        reset_dut;
        drive_edge(1, 1, 1);
        step;
        check_edge(1, 1, 1);
        rst_n = 0;
        #1;
        check_edge(0, 0, 0);
        check_value(edge_sel_dut.button_db_d, 0, "Reset clears db_d", "edge_sel_dut.button_db_d");
        check_value(edge_up_dut.button_db_d, 0, "Reset clears db_d", "edge_up_dut.button_db_d");
        check_value(edge_down_dut.button_db_d, 0, "Reset clears db_d", "edge_down_dut.button_db_d");
        drive_edge(0, 0, 0);
        @(negedge clk);
        rst_n = 1;
        repeat (3) begin
            step;
            check_edge(0, 0, 0);
        end
        finish_case;
    end
    endtask

    // Nhan 3 lan: lan 2 tao double va ket thuc cua so; lan 3 la lan dau cua cua so moi
    task DC_07;
    begin
        start_case(26, "DC-07");
        channel = 0;
        reset_dut;
        click_sel;
        repeat (5) tick_step;
        click_sel;
        check_value(sel_double_tick, 1, "Second click -> double", "sel_double_tick");
        repeat (5) tick_step;
        click_sel;
        check_value(sel_double_tick, 0, "Third click is not a double", "sel_double_tick");
        check_value(dc_dut.value_flag, 1, "Third click opens new window", "dc_dut.value_flag");
        finish_case;
    end
    endtask

    // Lan nhan thu hai o vi tri hop le cuoi cung (count = P-1, chua co tick het han)
    task DC_08;
    begin
        start_case(27, "DC-08");
        channel = 0;
        reset_dut;
        click_sel;
        repeat (P_DOUBLE_CLICK_COUNT - 1) tick_step;
        check_value(dc_dut.count, P_DOUBLE_CLICK_COUNT - 1, "Last in-window position", "dc_dut.count");
        click_sel;
        check_value(sel_double_tick, 1, "Second click just before expiry", "sel_double_tick");
        finish_case;
    end
    endtask

    // Reset khi dang cho lan nhan thu hai
    task DC_09;
    begin
        start_case(28, "DC-09");
        channel = 0;
        reset_dut;
        click_sel;
        repeat (10) tick_step;
        @(negedge clk);
        #(P_CLK_HALF/2);
        rst_n = 0;
        #1;
        check_value(dc_dut.value_flag, 0, "Reset clears pending click", "dc_dut.value_flag");
        check_value(dc_dut.count, 0, "Reset clears window count", "dc_dut.count");
        check_value(sel_double_tick, 0, "Reset clears double", "sel_double_tick");
        @(negedge clk);
        rst_n = 1;
        step;
        click_sel;
        check_value(sel_double_tick, 0, "Click after reset is a first click", "sel_double_tick");
        check_value(dc_dut.value_flag, 1, "Click after reset opens window", "dc_dut.value_flag");
        finish_case;
    end
    endtask

    // Checks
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

    task check_sync;
        input [31:0] expected_sel;
        input [31:0] expected_up;
        input [31:0] expected_down;
    begin
        check_value(sel_sync, expected_sel, "sel_sync", "sel_sync");
        check_value(up_sync, expected_up, "up_sync", "up_sync");
        check_value(down_sync, expected_down, "down_sync", "down_sync");
    end
    endtask

    task check_sync_stage;
        input [31:0] expected_sel;
        input [31:0] expected_up;
        input [31:0] expected_down;
    begin
        check_value(syn_sel_dut.meta_ff_1, expected_sel, "syn_sel_dut.meta_ff_1", "syn_sel_dut.meta_ff_1");
        check_value(syn_up_dut.meta_ff_1, expected_up, "syn_up_dut.meta_ff_1", "syn_up_dut.meta_ff_1");
        check_value(syn_down_dut.meta_ff_1, expected_down, "syn_down_dut.meta_ff_1", "syn_down_dut.meta_ff_1");
    end
    endtask

    task check_db;
        input [31:0] expected_sel;
        input [31:0] expected_up;
        input [31:0] expected_down;
    begin
        check_value(sel_db, expected_sel, "sel_db", "sel_db");
        check_value(up_db, expected_up, "up_db", "up_db");
        check_value(down_db, expected_down, "down_db", "down_db");
    end
    endtask

    task check_db_count;
        input [31:0] expected_sel;
        input [31:0] expected_up;
        input [31:0] expected_down;
    begin
        check_value(db_sel_dut.count, expected_sel, "db_sel_dut.count", "db_sel_dut.count");
        check_value(db_up_dut.count, expected_up, "db_up_dut.count", "db_up_dut.count");
        check_value(db_down_dut.count, expected_down, "db_down_dut.count", "db_down_dut.count");
    end
    endtask

    task check_edge;
        input [31:0] expected_sel;
        input [31:0] expected_up;
        input [31:0] expected_down;
    begin
        check_value(sel_tick, expected_sel, "sel_tick", "sel_tick");
        check_value(up_tick, expected_up, "up_tick", "up_tick");
        check_value(down_tick, expected_down, "down_tick", "down_tick");
    end
    endtask

    initial begin
        #(2000000.0 * P_CLK_HALF);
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

    task display_boundary;
    begin
        $display("NEEDS_DECISION DC-04 expiry_double=%b; set P_DOUBLE_AT_EXPIRY to 0 or 1 after spec decision", sel_double_tick);
    end
    endtask

endmodule
