module clock_divider #(
    parameter integer P_DIV_1KHZ = 1000,
    parameter integer P_DIV_1HZ  = 1000
)(
    input  wire clk,
    input  wire rst_n,

    output reg  tick_1khz,
    output reg  tick_1hz
);
    localparam integer PL_W_1KHZ = (P_DIV_1KHZ > 1) ? $clog2(P_DIV_1KHZ) : 1;
    localparam integer PL_W_1HZ  = (P_DIV_1HZ  > 1) ? $clog2(P_DIV_1HZ)  : 1;

    reg  [PL_W_1KHZ-1:0] count_1khz;
    reg  [PL_W_1HZ-1:0]  count_1hz;

    wire                 end_1khz;
    wire                 end_1hz;

    assign end_1khz = (count_1khz == P_DIV_1KHZ - 1);
    assign end_1hz  = (count_1hz  == P_DIV_1HZ  - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count_1khz <= {PL_W_1KHZ{1'b0}};
            tick_1khz  <= 1'b0;
        end else if (end_1khz) begin
            count_1khz <= {PL_W_1KHZ{1'b0}};
            tick_1khz  <= 1'b1;
        end else begin
            count_1khz <= count_1khz + 1'b1;
            tick_1khz  <= 1'b0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count_1hz <= {PL_W_1HZ{1'b0}};
            tick_1hz  <= 1'b0;
        end else begin
            tick_1hz <= 1'b0;
            if (end_1khz) begin
                if (end_1hz) begin
                    count_1hz <= {PL_W_1HZ{1'b0}};
                    tick_1hz  <= 1'b1;
                end else begin
                    count_1hz <= count_1hz + 1'b1;
                end
            end
        end
    end
endmodule
