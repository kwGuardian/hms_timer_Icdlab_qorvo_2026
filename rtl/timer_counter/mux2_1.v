module mux2_1 (
    input  wire [1:0] current_state,
    input  wire [4:0] bg_hour,
    input  wire [5:0] bg_min,
    input  wire [5:0] bg_sec,

    input  wire [4:0] set_hour,
    input  wire [5:0] set_min,
    input  wire [5:0] set_sec,

    output wire [4:0] h_out,
    output wire [5:0] m_out,
    output wire [5:0] s_out
);
    localparam [1:0] PL_NORMAL = 2'b00;

    wire edit_mode;

    assign edit_mode = (current_state != PL_NORMAL);
    assign h_out     = edit_mode ? set_hour : bg_hour;
    assign m_out     = edit_mode ? set_min  : bg_min;
    assign s_out     = edit_mode ? set_sec  : bg_sec;
endmodule
