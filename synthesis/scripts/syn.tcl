#=============================================================
# syn.tcl - Genus synthesis cho hms_timer
# Chay: cd synthesis && genus -f scripts/syn.tcl     (hoac: bash scripts/run_syn.sh)
#       genus.log / genus.cmd duoc chuyen vao logs/ o cuoi script
#=============================================================

#--- 1. Thu vien: sky130_scl_9T, corner ss 1.62V/125C (cham nhat -> chot setup)
set_db init_lib_search_path /eda/PDK/sky130_scl_9T_0.1.2/sky130_scl_9T/lib/
read_libs sky130_ss_1.62_125_nldm.lib

#--- 2. Duong dan RTL, gom ca thu muc con
set_db init_hdl_search_path {../rtl ../rtl/button ../rtl/timer_counter}

#--- 3. Gom moi file .v trong rtl/ va 2 thu muc con
set rtl_files [concat \
    [glob -nocomplain ../rtl/*.v] \
    [glob -nocomplain ../rtl/button/*.v] \
    [glob -nocomplain ../rtl/timer_counter/*.v]]

#--- 4. Bo counter.v mau va cac file testbench
set keep {}
foreach f $rtl_files {
    set name [file tail $f]
    if {$name eq "counter.v"} continue
    if {[string match -nocase "tb_*" $name] || [string match -nocase "*_tb.v" $name]} continue
    lappend keep $f
}
puts "INFO: doc [llength $keep] file RTL:"
foreach f $keep { puts "       $f" }

#--- 5. Doc RTL + elaborate
read_hdl $keep
elaborate hms_timer

#--- 6. Constraint
read_sdc constraints/hms_timer.sdc

#--- 7. Synthesis
set_db syn_generic_effort medium
set_db syn_map_effort     medium
set_db syn_opt_effort     medium

syn_generic
syn_map
syn_opt

#--- 8. Outputs (ghi truoc, de loi o phan report khong chan viec xuat netlist)
file mkdir outputs
write_hdl > outputs/hms_timer_netlist.v
write_sdc > outputs/hms_timer_sdc.sdc
write_sdf -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split > outputs/delays.sdf

#--- 9. Reports
file mkdir reports
report_qor    > reports/report_qor.rpt
report_timing > reports/report_timing.rpt
report_area   > reports/report_area.rpt
report_power  > reports/report_power.rpt

#--- 10. Gom log/cmd cua Genus vao logs/ (khi chay "genus -f scripts/syn.tcl" khong co -log)
#        Linux cho doi ten file dang mo: Genus ghi tiep phan con lai vao file da chuyen.
file mkdir logs
foreach f [glob -nocomplain genus.log* genus.cmd*] {
    file rename -force $f logs/[file tail $f]
}

#--- 11. Xoa fv/: Genus tu tao (du lieu cho Conformal LEC), khong dung den
#        Muon giu de chay LEC thi xoa dong duoi.
file delete -force fv

exit 0
