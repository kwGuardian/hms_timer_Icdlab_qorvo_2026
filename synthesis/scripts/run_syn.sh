#!/bin/bash
#=============================================================
# run_syn.sh - Chay tong hop (Genus) cho hms_timer
#
# Dat file nay trong:  code/synthesis/scripts/  (canh syn.tcl)
# Cach dung (chay tu dau cung duoc):
#   bash scripts/run_syn.sh          chay tong hop + tom tat ket qua
#   bash scripts/run_syn.sh clean    xoa ket qua cu
#   GENUS_HOME=/duong/dan bash scripts/run_syn.sh   chi dinh cho cai Genus
#=============================================================

#--- 1. Duong dan (tinh theo vi tri cua script)
SYN_DIR=$(cd "$(dirname "$0")/.." && pwd)        # code/synthesis
cd "$SYN_DIR" || exit 1

LIB=/eda/PDK/sky130_scl_9T_0.1.2/sky130_scl_9T/lib/sky130_ss_1.62_125_nldm.lib
SDC=constraints/hms_timer.sdc
TCL=scripts/syn.tcl
NETLIST=outputs/hms_timer_netlist.v

#--- 2. Che do clean: chi xoa file do Genus sinh ra
if [ "$1" = "clean" ]; then
    rm -rf genus.log* genus.cmd* .rs_*.tstamp outputs reports fv logs
    echo "Da xoa ket qua cu."
    exit 0
fi

#--- 3. Moi truong tool (giong lint/run_hal.sh; chi dat neu chua co)
export CDS_LIC_FILE=${CDS_LIC_FILE:-/home/cadence/license/license.dat:/home/cadence/ocad/tools/licsrv/licenses/cds.license.dat}
if ! command -v genus >/dev/null 2>&1; then
    if [ -z "$GENUS_HOME" ]; then
        # tim ban cai trong /home/cadence (vd GENUS231/bin/genus)
        GENUS_BIN=$(ls -d /home/cadence/GENUS*/bin/genus /home/cadence/GENUS*/tools.lnx86/bin/genus 2>/dev/null | sort | tail -n 1)
        [ -n "$GENUS_BIN" ] && GENUS_HOME=$(dirname "$(dirname "$GENUS_BIN")")
    fi
    [ -n "$GENUS_HOME" ] && export PATH=$GENUS_HOME/bin:$GENUS_HOME/tools.lnx86/bin:$PATH
fi
if ! command -v genus >/dev/null 2>&1; then
    echo "ERROR: khong tim thay genus. Chay lai voi: GENUS_HOME=/duong/dan/GENUSxxx bash $0"
    exit 1
fi
echo "INFO: genus = $(command -v genus)"

#--- 4. Kiem tra file dau vao
for f in "$LIB" "$SDC" "$TCL" ../rtl/hms_timer.v; do
    if [ ! -f "$f" ]; then
        echo "ERROR: thieu $f (duong dan tuong doi tinh tu $SYN_DIR)"
        exit 1
    fi
done
echo "INFO: thu vien = $LIB"
echo "INFO: SDC      = $SDC"

#--- 5. Chay Genus
#       < /dev/null: neu syn.tcl loi giua chung, Genus doc EOF va thoat (khong treo o dau nhac)
#       -log: Genus ghi <ten>.log va <ten>.cmd vao logs/ (khong rai o thu muc synthesis/)
mkdir -p logs
LOGBASE=logs/genus_$(date +%Y%m%d_%H%M%S)
LOG=$LOGBASE.log
rm -f "$NETLIST" reports/report_qor.rpt   # khong doc nham ket qua cu
echo "INFO: genus -log $LOGBASE -f $TCL"
genus -log "$LOGBASE" -f "$TCL" < /dev/null
RC=$?
# phong khi ban Genus dat ten log khac: lay log moi nhat trong logs/
[ -f "$LOG" ] || LOG=$(ls -t logs/genus*.log* 2>/dev/null | head -n 1)

#--- 6. Tom tat ket qua
NERR=$(grep -cE '^Error' "$LOG")
echo ""
echo "================ KET QUA TONG HOP ================"
if [ "$NERR" -eq 0 ] && [ -s "$NETLIST" ]; then
    echo " Trang thai : OK (genus thoat voi ma $RC)"
else
    echo " Trang thai : LOI ($NERR dong Error, genus thoat voi ma $RC)"
    grep -E -A2 '^Error' "$LOG" | head -n 20
fi
if [ -f reports/report_qor.rpt ]; then
    echo " Timing (Group  Slack(ps)  TNS  So duong vi pham):"
    grep -E '^clk +[-0-9.]+ +[-0-9.]+ +[0-9]+' reports/report_qor.rpt | sed 's/^/   /'
    grep -E 'Sequential Instance Count|Leaf Instance Count|Total Cell Area' reports/report_qor.rpt | sed 's/^/ /'
fi
echo " Canh bao theo ma (bo qua duoc: LBR-9 ANTENNA, SYNTH-33, RTLOPT-55, PWRA-*):"
grep -oE '^Warning *:.*\[[A-Z]+-[0-9]+\]' "$LOG" | grep -oE '\[[A-Z]+-[0-9]+\]' | sort | uniq -c | sort -rn | sed 's/^/   /'
echo "=================================================="
echo "Log     : $SYN_DIR/$LOG"
echo "Netlist : $SYN_DIR/$NETLIST"
echo "Reports : $SYN_DIR/reports/"
[ "$NERR" -eq 0 ] && [ -s "$NETLIST" ]
