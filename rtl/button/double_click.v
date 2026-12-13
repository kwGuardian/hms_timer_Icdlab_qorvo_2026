module double_click #(
    parameter integer P_DOUBLE_CLICK_COUNT = 300
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tick_1khz,
    input  wire [1:0] current_state,
    input  wire       sel_tick,

    output reg        sel_double_tick
);
    localparam [1:0]   PL_NORMAL = 2'b00;
    localparam integer PL_CNT_W  = (P_DOUBLE_CLICK_COUNT > 1) ? $clog2(P_DOUBLE_CLICK_COUNT) : 1;

    wire                normal;
    wire                expire;
    wire                first_flag;
    wire                control_reset;

    reg                 value_flag;
    reg  [PL_CNT_W-1:0] count;

// to hop
    assign normal        = (current_state == PL_NORMAL);
    assign expire        = value_flag & tick_1khz & (count == P_DOUBLE_CLICK_COUNT - 1);
    assign first_flag    = normal & sel_tick & ~value_flag;
    assign control_reset = ~normal | expire | (value_flag & sel_tick);

// co nho lan nhan thu nhat
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            value_flag <= 1'b0;
        else if (control_reset)
            value_flag <= 1'b0;
        else if (first_flag)
            value_flag <= 1'b1;
    end

// bo dem cua so nhan dup
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            count <= {PL_CNT_W{1'b0}};
        else if (control_reset || first_flag)
            count <= {PL_CNT_W{1'b0}};
        else if (value_flag && tick_1khz)
            count <= count + 1'b1;
    end

// xung nhan dup: het han uu tien hon lan nhan thu hai
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sel_double_tick <= 1'b0;
        else
            sel_double_tick <= normal & sel_tick & value_flag & ~expire;
    end
endmodule
