# =============================================================================
# hms_timer_de2_70.sdc - rang buoc TimeQuest cho kit DE2-70
#   Clock he thong: CLK_50 = 50 MHz (chu ky 20 ns)
# =============================================================================
create_clock -name CLK_50 -period 20.000 [get_ports CLK_50]
derive_clock_uncertainty

# Nut bam bat dong bo (KEY[0] -> reset_sync, KEY[3:1] -> button_synchronizer 2 FF)
set_false_path -from [get_ports {KEY[*]}]

# LED / 7-seg: tin hieu hien thi tinh, khong can rang buoc output delay
set_false_path -to [get_ports {LEDR[*] LEDG[*]}]
set_false_path -to [get_ports {HEX*}]
