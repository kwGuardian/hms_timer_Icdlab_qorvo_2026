// =============================================================================
// hms_timer_de2_70_top - wrapper nap hms_timer len kit Altera DE2-70
//   (Cyclone II EP2C70F896C6)
//
//   Clock : CLK_50 (50 MHz, PIN_AD15) dua thang vao hms_timer.
//           P_DIV_1KHZ = 50000 -> tick_1khz = 1 kHz, tick_1hz = 1 Hz
//           (spec goc dung clk 1 MHz voi P_DIV_1KHZ = 1000; chi doi tham so,
//            khong sua RTL).
//
//   Nut bam (KEY tich cuc MUC THAP tren kit, RTL can tich cuc MUC CAO):
//     KEY[0] -> rst_n   (nhan = reset)
//     KEY[3] -> sel_in  (dao)
//     KEY[2] -> up_in   (dao)
//     KEY[1] -> down_in (dao)
//
//   Hien thi (7-seg tich cuc muc thap, doan 0..6 = a..g):
//     HEX5 HEX4 . HEX3 HEX2 . HEX1 HEX0  =  HH . MM . SS
//     HEX7, HEX6 tat
//   LED:
//     LEDR[16:12] = h_out, LEDR[11:6] = m_out, LEDR[5:0] = s_out (nhi phan)
//     LEDG[3:0]   = trang thai KEY (sang khi dang nhan)
//     LEDG[8]     = s_out[0] (nhay theo giay, LED giua cum 7-seg)
// =============================================================================
module hms_timer_de2_70_top #(
    parameter integer P_DIV_1KHZ           = 50000,  // 50 MHz / 50000 = 1 kHz
    parameter integer P_DIV_1HZ            = 1000,   // 1 kHz / 1000   = 1 Hz
    parameter integer P_DEBOUNCE_COUNT     = 10,     // 10 ms
    parameter integer P_DOUBLE_CLICK_COUNT = 300     // 300 ms
)(
    input  wire        CLK_50,
    input  wire [3:0]  KEY,

    output wire [17:0] LEDR,
    output wire [8:0]  LEDG,

    output wire [6:0]  HEX0_D,
    output wire        HEX0_DP,
    output wire [6:0]  HEX1_D,
    output wire        HEX1_DP,
    output wire [6:0]  HEX2_D,
    output wire        HEX2_DP,
    output wire [6:0]  HEX3_D,
    output wire        HEX3_DP,
    output wire [6:0]  HEX4_D,
    output wire        HEX4_DP,
    output wire [6:0]  HEX5_D,
    output wire        HEX5_DP,
    output wire [6:0]  HEX6_D,
    output wire        HEX6_DP,
    output wire [6:0]  HEX7_D,
    output wire        HEX7_DP
);
    wire [4:0] h_out;
    wire [5:0] m_out;
    wire [5:0] s_out;

    // ------------------------------------------------------------------ DUT
    hms_timer #(
        .P_DIV_1KHZ          (P_DIV_1KHZ),
        .P_DIV_1HZ           (P_DIV_1HZ),
        .P_DEBOUNCE_COUNT    (P_DEBOUNCE_COUNT),
        .P_DOUBLE_CLICK_COUNT(P_DOUBLE_CLICK_COUNT)
    ) u_hms_timer (
        .clk     (CLK_50),
        .rst_n   (KEY[0]),
        .sel_in  (~KEY[3]),
        .up_in   (~KEY[2]),
        .down_in (~KEY[1]),
        .h_out   (h_out),
        .m_out   (m_out),
        .s_out   (s_out)
    );

    // ------------------------------------------------- nhi phan -> 2 chu so
    wire [3:0] h_tens = {1'b0, h_out} / 6'd10;
    wire [3:0] h_ones = {1'b0, h_out} % 6'd10;
    wire [3:0] m_tens = m_out / 6'd10;
    wire [3:0] m_ones = m_out % 6'd10;
    wire [3:0] s_tens = s_out / 6'd10;
    wire [3:0] s_ones = s_out % 6'd10;

    // ------------------------------------------------------------- 7-seg
    seg7_decoder u_hex0 (.digit(s_ones), .blank(1'b0), .seg_n(HEX0_D));
    seg7_decoder u_hex1 (.digit(s_tens), .blank(1'b0), .seg_n(HEX1_D));
    seg7_decoder u_hex2 (.digit(m_ones), .blank(1'b0), .seg_n(HEX2_D));
    seg7_decoder u_hex3 (.digit(m_tens), .blank(1'b0), .seg_n(HEX3_D));
    seg7_decoder u_hex4 (.digit(h_ones), .blank(1'b0), .seg_n(HEX4_D));
    seg7_decoder u_hex5 (.digit(h_tens), .blank(1'b0), .seg_n(HEX5_D));
    seg7_decoder u_hex6 (.digit(4'd0),   .blank(1'b1), .seg_n(HEX6_D));
    seg7_decoder u_hex7 (.digit(4'd0),   .blank(1'b1), .seg_n(HEX7_D));

    // dau cham ngan cach HH.MM.SS (muc thap = sang)
    assign HEX0_DP = 1'b1;
    assign HEX1_DP = 1'b1;
    assign HEX2_DP = 1'b0;
    assign HEX3_DP = 1'b1;
    assign HEX4_DP = 1'b0;
    assign HEX5_DP = 1'b1;
    assign HEX6_DP = 1'b1;
    assign HEX7_DP = 1'b1;

    // ---------------------------------------------------------------- LED
    assign LEDR = {1'b0, h_out, m_out, s_out};
    assign LEDG = {s_out[0], 4'b0000, ~KEY};

endmodule


// =============================================================================
// seg7_decoder - BCD -> 7 doan, tich cuc muc thap (DE2-70)
//   seg_n[0]=a (tren), [1]=b, [2]=c, [3]=d, [4]=e, [5]=f, [6]=g (giua)
// =============================================================================
module seg7_decoder (
    input  wire [3:0] digit,
    input  wire       blank,
    output reg  [6:0] seg_n
);
    always @(*) begin
        if (blank) begin
            seg_n = 7'b111_1111;
        end else begin
            case (digit)
                4'd0:    seg_n = 7'b100_0000;
                4'd1:    seg_n = 7'b111_1001;
                4'd2:    seg_n = 7'b010_0100;
                4'd3:    seg_n = 7'b011_0000;
                4'd4:    seg_n = 7'b001_1001;
                4'd5:    seg_n = 7'b001_0010;
                4'd6:    seg_n = 7'b000_0010;
                4'd7:    seg_n = 7'b111_1000;
                4'd8:    seg_n = 7'b000_0000;
                4'd9:    seg_n = 7'b001_0000;
                default: seg_n = 7'b011_1111;   // dau "-"
            endcase
        end
    end
endmodule
