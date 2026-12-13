module edit_value (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [1:0] current_state,
    input  wire       finish,
    input  wire       enable,
    input  wire       up_tick,
    input  wire [4:0] bg_hour,
    input  wire [5:0] bg_min,
    input  wire [5:0] bg_sec,

    output reg  [4:0] set_hour,
    output reg  [5:0] set_min,
    output reg  [5:0] set_sec
);
    localparam [1:0] PL_NORMAL   = 2'b00;
    localparam [1:0] PL_SET_HOUR = 2'b01;
    localparam [1:0] PL_SET_MIN  = 2'b10;
    localparam [1:0] PL_SET_SEC  = 2'b11;
    localparam [4:0] PL_HOUR_MAX = 5'd23;
    localparam [5:0] PL_MS_MAX   = 6'd59;

    wire      edit_mode;
    wire      capture;      // tin hieu reset: chu ky dau phien
    reg       edit_mode_d;  // edit_mode cua chu ky truoc

    reg [4:0] next_hour;
    reg [5:0] next_min;
    reg [5:0] next_sec;

    assign edit_mode = (current_state != PL_NORMAL);
    assign capture   = edit_mode & ~edit_mode_d;

// thanh ghi nho edit_mode
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            edit_mode_d <= 1'b0;
        end else begin
            edit_mode_d <= edit_mode;
        end
    end

// to hop: gia tri ke tiep
    always @(*) begin
        next_hour = set_hour;
        next_min  = set_min;
        next_sec  = set_sec;
        if (capture) begin
            next_hour = bg_hour;
            next_min  = bg_min;
            next_sec  = bg_sec;
        end else if (enable && !finish) begin
            case (current_state)
                PL_SET_HOUR: begin
                    if (up_tick)
                        next_hour = (set_hour >= PL_HOUR_MAX) ? 5'd0 : set_hour + 5'd1;
                    else
                        next_hour = (set_hour == 5'd0) ? PL_HOUR_MAX : set_hour - 5'd1;
                end
                PL_SET_MIN: begin
                    if (up_tick)
                        next_min = (set_min >= PL_MS_MAX) ? 6'd0 : set_min + 6'd1;
                    else
                        next_min = (set_min == 6'd0) ? PL_MS_MAX : set_min - 6'd1;
                end
                PL_SET_SEC: begin
                    if (up_tick)
                        next_sec = (set_sec >= PL_MS_MAX) ? 6'd0 : set_sec + 6'd1;
                    else
                        next_sec = (set_sec == 6'd0) ? PL_MS_MAX : set_sec - 6'd1;
                end
                default: begin
                end
            endcase
        end
    end

// tuan tu: thanh ghi chinh
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            set_hour <= 5'd0;
            set_min  <= 6'd0;
            set_sec  <= 6'd0;
        end else begin
            set_hour <= next_hour;
            set_min  <= next_min;
            set_sec  <= next_sec;
        end
    end
endmodule
