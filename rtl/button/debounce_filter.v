module debounce_filter #(
    parameter integer P_DEBOUNCE_COUNT = 10
)(
    input  wire clk,
    input  wire rst_n,
    input  wire tick_1khz,
    input  wire button_sync,

    output reg  button_db
);
    localparam integer PL_CNT_W = $clog2(P_DEBOUNCE_COUNT + 1);

    reg  [PL_CNT_W-1:0] count;

    wire different;
    wire at_limit;
    wire accept;

    assign different = button_sync ^ button_db;
    assign at_limit  = (count == P_DEBOUNCE_COUNT);
    assign accept    = different & at_limit & tick_1khz;

// bo dem xac nhan (different = 0 uu tien xoa)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= {PL_CNT_W{1'b0}};
        end else if (!different) begin
            count <= {PL_CNT_W{1'b0}};
        end else if (tick_1khz) begin
            if (at_limit)
                count <= {PL_CNT_W{1'b0}};
            else
                count <= count + 1'b1;
        end
    end

// FF luu trang thai da loc
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            button_db <= 1'b0;
        end else if (accept) begin
            button_db <= button_sync;
        end
    end
endmodule
