#!/usr/bin/env bash
# =============================================================================
# run_gls.sh - mo phong netlist sau tong hop (gate-level simulation) bang Xcelium
#
#   bash verify/testbench/scripts/run_gls.sh          netlist + delay that tu SDF (mac dinh)
#   bash verify/testbench/scripts/run_gls.sh nosdf    netlist, khong delay (chi kiem chuc nang)
#   bash verify/testbench/scripts/run_gls.sh clean    xoa ket qua GLS
#
# Dau vao:
#   synthesis/outputs/hms_timer_netlist.v   netlist do Genus ghi ra
#   synthesis/outputs/delays.sdf            delay cell (corner ss 1.62V/125C)
#   model Verilog cua cell sky130_scl_9T    (tu tim trong thu muc PDK ben duoi)
#   verify/testbench/tb/top/tb_hms_wave.v   TB black-box + mo hinh tham chieu, chay voi -define GLS
#     (GLS: tham so that 1000 x 1000, debounce 10, nhan dup 300 = dung gia tri luc tong hop)
#
# Ket qua: verify/testbench/sim/gls/
#   gls_<che_do>_<ngay>.log   log mo phong (PASS = SUMMARY errors=0)
#   sdf_annotate.log          bao cao gan SDF
#   func_cov_gls.txt          functional coverage
# =============================================================================
set -u
cd "$(dirname "$0")/../../.." || exit 2               # thu muc code/

PDK_DIR=/eda/PDK/sky130_scl_9T_0.1.2/sky130_scl_9T
NETLIST=synthesis/outputs/hms_timer_netlist.v
SDF=synthesis/outputs/delays.sdf
OUT=verify/testbench/sim/gls
MODE=${1:-sdf}

if [ "$MODE" = clean ]; then
    rm -rf "$OUT"
    echo "Da xoa $OUT"
    exit 0
fi
case "$MODE" in sdf|nosdf) ;; *) sed -n '3,6p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;; esac

#--- 1. Moi truong tool (giong verify/lint/run_hal.sh; chi dat neu chua co)
export CDS_LIC_FILE=${CDS_LIC_FILE:-/home/cadence/license/license.dat:/home/cadence/ocad/tools/licsrv/licenses/cds.license.dat}
if ! command -v xrun >/dev/null 2>&1; then
    export PATH=/home/cadence/XCELIUM2509/tools.lnx86/bin:$PATH
fi
command -v xrun >/dev/null 2>&1 || { echo "ERROR: khong tim thay xrun"; exit 2; }
echo "INFO: xrun     = $(command -v xrun)"

#--- 2. Model Verilog cua cell: file .v trong PDK co dinh nghia cell DFFRX1
CELL_V=$(grep -rl --include='*.v' -E '^[[:space:]]*module[[:space:]]+DFFRX1\b' "$PDK_DIR" 2>/dev/null | head -n 1)
if [ -z "$CELL_V" ]; then
    echo "ERROR: khong tim thay model Verilog cua cell (module DFFRX1) trong $PDK_DIR"
    echo "       Chay: find $PDK_DIR -name '*.v' | head   va gui ket qua."
    exit 2
fi
echo "INFO: cell     = $CELL_V"

for f in "$NETLIST" verify/testbench/tb/top/tb_hms_wave.v; do
    [ -f "$f" ] || { echo "ERROR: thieu $f"; exit 2; }
done
OPTS="-define GLS"
if [ "$MODE" = sdf ]; then
    [ -f "$SDF" ] || { echo "ERROR: thieu $SDF"; exit 2; }
    OPTS="$OPTS -define GLS_SDF"
fi
echo "INFO: netlist  = $NETLIST"
[ "$MODE" = sdf ] && echo "INFO: sdf      = $SDF"

#--- 3. Chay
mkdir -p "$OUT"
STAMP=$(date +%Y%m%d_%H%M%S)
LOG=$OUT/gls_${MODE}_$STAMP.log
echo "INFO: dang chay (~1e8 chu ky clk = ~70 s mo phong, co the mat vai phut) ..."
# shellcheck disable=SC2086
xrun -64bit -timescale 1ns/1ps -nolog $OPTS \
     -xmlibdirname "$OUT/xcelium.d" \
     -v "$CELL_V" \
     "$NETLIST" \
     verify/testbench/env/hms_func_cov.v \
     verify/testbench/env/hms_ref_model.v \
     verify/testbench/tb/top/tb_hms_wave.v \
     -top tb_hms_wave > "$LOG" 2>&1
RC=$?

#--- 4. Tom tat
ERR=$(sed -nE 's/^ *SUMMARY:? +checks=[0-9]+ +errors=([0-9]+).*/\1/p' "$LOG" | tail -n 1)
if [ -n "$ERR" ] && [ "$ERR" -eq 0 ] && ! grep -Eq '\*[EF],|(^| )FAIL([ :]|$)' "$LOG"; then
    RES=PASS
else
    RES=FAIL
fi
echo ""
echo "================ KET QUA GLS ($MODE) ================"
echo " Ket qua     : $RES  (xrun thoat voi ma $RC)"
grep -E 'SUMMARY|INFO SCOREBOARD' "$LOG" | sed 's/^/ /'
grep -E '^FAIL' "$LOG" | head -n 10 | sed 's/^/ /'
grep -E '\*[EF],' "$LOG" | head -n 10 | sed 's/^/ /'
echo " Vi pham timing check (setup/hold/recovery): $(grep -ci 'timing violation' "$LOG")"
if [ "$MODE" = sdf ]; then
    echo " Canh bao SDF: $(grep -cE '\*W,SDF' "$LOG")  (chi tiet: $OUT/sdf_annotate.log)"
fi
echo "====================================================="
echo "Log: $LOG"
[ "$RES" = PASS ]
