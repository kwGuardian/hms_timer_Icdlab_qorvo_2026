module controller (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [1:0] current_state,
    input  wire       sel_tick,
    input  wire       up_tick,
    input  wire       down_tick,
    input  wire       timeout_5s,

    output wire       finish,
    output wire       enable,
    output wire       update_en
);
    localparam [1:0] PL_NORMAL  = 2'b00;
    localparam [1:0] PL_SET_SEC = 2'b11;

    wire edit_mode;     // dang trong phien cai dat
    wire state_sec;     // current_state == SET_SEC
    reg  changed;       // da co it nhat 1 thao tac chinh trong phien

// to hop
    assign edit_mode = (current_state != PL_NORMAL);
    assign state_sec = (current_state == PL_SET_SEC);
    assign finish    = timeout_5s | (state_sec & sel_tick);
    assign enable    = edit_mode & ~sel_tick & (up_tick ^ down_tick);
    assign update_en = finish & changed;

// co changed
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            changed <= 1'b0;
        end else if (finish) begin
            changed <= 1'b0;
        end else if (enable) begin
            changed <= 1'b1;
        end
    end
endmodule
