# =============================================================================
# hms_timer.sdc - rang buoc thoi gian cho hms_timer (don vi ns, pF)
#   Clock he thong 1 MHz theo spec (P_DIV_1KHZ = 1000).
#   Thu vien: sky130 (sky130_ss_1.62_125_nldm.lib).
#   Gia tri dung voi lan tong hop 01/12/2026 (dung lai tu outputs/hms_timer_sdc.sdc
#   do Genus ghi ra; ban goc hms.sdc nam tren server).
# =============================================================================
set_units -time 1000ps
set_units -capacitance 1000fF

set CLK_PERIOD 1000.0
set IN_PORTS   [get_ports {rst_n sel_in up_in down_in}]
set OUT_PORTS  [get_ports {h_out[*] m_out[*] s_out[*]}]

# --- Clock
create_clock -name clk -period $CLK_PERIOD -waveform {0.0 500.0} [get_ports clk]
set_clock_transition 0.2 [get_clocks clk]
set_clock_uncertainty -setup 5.0 [get_clocks clk]
set_clock_uncertainty -hold  0.1 [get_clocks clk]

# --- Dau vao: rst_n va 3 nut bam (deu qua bo dong bo 2 FF ben trong)
set_input_delay  -max 100.0 -clock [get_clocks clk] $IN_PORTS
set_input_delay  -min   0.0 -clock [get_clocks clk] $IN_PORTS
# BUFX2 chi co 1 chan ra nen khong can -pin (tranh sai ten chan Y/Z)
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 $IN_PORTS

# --- Dau ra: h_out / m_out / s_out
set_output_delay -max 300.0 -clock [get_clocks clk] $OUT_PORTS
set_output_delay -min   0.0 -clock [get_clocks clk] $OUT_PORTS
set_load -pin_load 0.01 $OUT_PORTS

# --- Luat thiet ke
set_max_fanout     32  [current_design]
set_max_transition 0.5 [current_design]
