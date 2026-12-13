module timeout_5s_counter (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tick_1hz,
    input  wire [1:0] current_state,
    input  wire       sel_tick,
    input  wire       up_tick,
    input  wire       down_tick,

    output reg        timeout_5s
);
    localparam [1:0] PL_NORMAL        = 2'b00;
    localparam [2:0] PL_TIMEOUT_COUNT = 3'd5;   // count = 5 truoc canh -> xung thu 6

    reg  [2:0] count;
    reg        fired;

    wire       timeout_en;
    wire       counter_en;
    wire       counter_reset;
    wire       expire;

// enable / reset / expire (to hop)
    assign timeout_en    = (current_state != PL_NORMAL);
    assign counter_en    = tick_1hz & timeout_en & ~fired;
    assign counter_reset = ~timeout_en | sel_tick | up_tick | down_tick;
    assign expire        = counter_en & (count >= PL_TIMEOUT_COUNT);

// bo dem + co fired (tuan tu). Uu tien: reset > counter_reset > expire > dem
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 3'd0;
            fired <= 1'b0;
        end else if (counter_reset) begin
            count <= 3'd0;
            fired <= 1'b0;
        end else if (expire) begin
            count <= 3'd0;
            fired <= 1'b1;
        end else if (counter_en) begin
            count <= count + 3'd1;
        end
    end

// xung timeout rong 1 chu ky clk
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timeout_5s <= 1'b0;
        end else begin
            timeout_5s <= expire & ~counter_reset;
        end
    end
endmodule
