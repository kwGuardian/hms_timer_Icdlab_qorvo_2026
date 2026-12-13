#!/usr/bin/env bash
# =============================================================================
# run_cadence.sh - kiem chung hms_timer bang Jasper (formal) va IMC (coverage)
#
#   bash verify/testbench/scripts/run_cadence.sh jasper   chung minh SVA bang JasperGold FPV
#   bash verify/testbench/scripts/run_cadence.sh cov      mo phong Xcelium COVERAGE=1 SVA=1 roi gop bang IMC
#   bash verify/testbench/scripts/run_cadence.sh imc      chi gop coverage da co bang IMC
#   bash verify/testbench/scripts/run_cadence.sh all      jasper + cov
#   bash verify/testbench/scripts/run_cadence.sh clean    xoa ket qua jasper/imc
#
# Bien moi truong (tuy chon):
#   FV_DIV_1KHZ=4 FV_DIV_1HZ=4 FV_DEBOUNCE=1 FV_DBLCLICK=8   tham so thu nho cho formal (P_DIV_1KHZ >= 3)
#   FV_TIME=10m                     gioi han thoi gian prove
#   JASPER_HOME / XCELIUM_HOME      thu muc cai tool neu jg / imc / xrun chua co trong PATH
#   IMC_TESTS="07_System 11_Wave"   chi gop cac test nay (mac dinh: moi test co coverage)
#
# Ket qua:
#   verify/testbench/sim/formal/jg_<ngay>/   jg.log, properties.txt, summary.txt
#   verify/testbench/sim/cov/imc/            merged/, summary.txt, html/
# =============================================================================
set -u
cd "$(dirname "$0")/../../.." || exit 2               # thu muc code/
ROOT=$(pwd)

TB=verify/testbench
SVA_DIR=$TB/sva
COV_DIR=$TB/sim/cov/xcelium                           # simulation.sh ghi coverage vao day
IMC_OUT=$TB/sim/cov/imc
FV_OUT_BASE=$TB/sim/formal
MODE=${1:-}

usage() { sed -n '3,18p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
die()   { echo "ERROR: $*" >&2; exit 2; }

# -----------------------------------------------------------------------------
# 1. Moi truong tool (giong lint/run_hal.sh; chi dat neu chua co)
# -----------------------------------------------------------------------------
export CDS_LIC_FILE=${CDS_LIC_FILE:-/home/cadence/license/license.dat:/home/cadence/ocad/tools/licsrv/licenses/cds.license.dat}
[ -n "${XCELIUM_HOME:-}" ] || XCELIUM_HOME=/home/cadence/XCELIUM2509

# find_tool <lenh> <bien HOME>: tim trong PATH, $HOME_tool, roi /home/cadence/*
find_tool() {
    local exe=$1 home=${2:-} cand d
    command -v "$exe" >/dev/null 2>&1 && return 0
    for d in "$home" /home/cadence/*; do
        [ -n "$d" ] || continue
        for cand in "$d/bin/$exe" "$d/tools.lnx86/bin/$exe" "$d/tools/bin/$exe"; do
            if [ -x "$cand" ]; then
                export PATH="$(dirname "$cand"):$PATH"
                return 0
            fi
        done
    done
    return 1
}

# -----------------------------------------------------------------------------
# 2. Jasper FPV: chung minh cac assertion trong verify/testbench/sva
# -----------------------------------------------------------------------------
run_jasper() {
    find_tool jg "${JASPER_HOME:-}" || die "khong tim thay jg. Chay lai voi JASPER_HOME=/duong/dan/JASPERxxxx"
    echo "INFO: jg = $(command -v jg)"
    [ -f "$SVA_DIR/hms_sva_bind.sv" ] || die "thieu $SVA_DIR/hms_sva_bind.sv"

    local out="$FV_OUT_BASE/jg_$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$out"

    # Jasper chi elaborate 1 top (hms_timer) nen lay cac dong bind ra file rieng
    # (bind o muc compilation unit); nguon van la hms_sva_bind.sv.
    grep -E '^[[:space:]]*bind[[:space:]]' "$SVA_DIR/hms_sva_bind.sv" > "$out/jg_bind.sv"
    [ -s "$out/jg_bind.sv" ] || die "khong doc duoc dong bind nao trong hms_sva_bind.sv"

    export HMS_ROOT=$ROOT JG_OUT=$ROOT/$out
    # P_DIV_1KHZ >= 3: xung phim ra sau tick_1khz 2 clk; P = 2 lam phim trung tick_1hz (A5 sai gia)
    export FV_DIV_1KHZ=${FV_DIV_1KHZ:-4} FV_DIV_1HZ=${FV_DIV_1HZ:-4}
    export FV_DEBOUNCE=${FV_DEBOUNCE:-1} FV_DBLCLICK=${FV_DBLCLICK:-8}
    export FV_TIME=${FV_TIME:-10m}

    cat > "$out/jg_fpv.tcl" <<'EOF'
# Sinh tu dong boi run_cadence.sh - Jasper FPV cho hms_timer
set ROOT $::env(HMS_ROOT)
set OUT  $::env(JG_OUT)
clear -all

# RTL (giong synthesis/scripts/syn.tcl: moi .v trong rtl/ va 2 thu muc con)
set rtl [lsort [concat [glob $ROOT/rtl/*.v] [glob $ROOT/rtl/button/*.v] [glob $ROOT/rtl/timer_counter/*.v]]]
analyze -sv {*}$rtl

# SVA checker + bind
set sva {}
foreach f {clock_divider_sva fsm_sva timeout_5s_sva timer_counter_sva background_sva hms_timer_sva} {
    lappend sva $ROOT/verify/testbench/sva/$f.sv
}
analyze -sv {*}$sva $OUT/jg_bind.sv

# Tham so thu nho cho formal (cau truc mach giu nguyen, chi doi do dai bo dem)
elaborate -top hms_timer \
    -parameter P_DIV_1KHZ           $::env(FV_DIV_1KHZ) \
    -parameter P_DIV_1HZ            $::env(FV_DIV_1HZ) \
    -parameter P_DEBOUNCE_COUNT     $::env(FV_DEBOUNCE) \
    -parameter P_DOUBLE_CLICK_COUNT $::env(FV_DBLCLICK)

clock clk
reset -expression {!rst_n}
# Sau giai doan reset, rst_n giu 1 (reset giua chung khong thuoc pham vi chung minh)
assume -name asm_rst_released {rst_n}

set_prove_time_limit $::env(FV_TIME)
prove -all

# Ket qua tung property: <trang thai> <ten>
if {[catch {
    set fh [open $OUT/properties.txt w]
    foreach p [lsort [get_property_list]] { puts $fh "[get_status $p]\t$p" }
    close $fh
} msg]} { puts "WARN: khong ghi duoc properties.txt: $msg" }
exit
EOF

    echo "INFO: tham so formal: P_DIV_1KHZ=$FV_DIV_1KHZ P_DIV_1HZ=$FV_DIV_1HZ P_DEBOUNCE_COUNT=$FV_DEBOUNCE P_DOUBLE_CLICK_COUNT=$FV_DBLCLICK"
    echo "INFO: jg -batch -tcl $out/jg_fpv.tcl  (gioi han $FV_TIME, log: $out/jg.log)"
    jg -batch -proj "$out/jgproject" -tcl "$out/jg_fpv.tcl" < /dev/null > "$out/jg.log" 2>&1
    local rc=$?

    # Tom tat: bang SUMMARY cua prove -all + danh sach property cex/undetermined
    {
        echo "Jasper FPV hms_timer  ($(date '+%Y-%m-%d %H:%M'))"
        echo "Tham so: P_DIV_1KHZ=$FV_DIV_1KHZ P_DIV_1HZ=$FV_DIV_1HZ P_DEBOUNCE_COUNT=$FV_DEBOUNCE P_DOUBLE_CLICK_COUNT=$FV_DBLCLICK"
        sed -n '/^[[:space:]]*SUMMARY[[:space:]]*$/,/^[[:space:]]*$/p; /Properties Considered/,/- error[[:space:]]*:/p' "$out/jg.log" | awk '!seen[$0]++'
        if [ -s "$out/properties.txt" ]; then
            echo
            echo "So property theo trang thai:"
            cut -f1 "$out/properties.txt" | sort | uniq -c | sed 's/^/  /'
            echo
            echo "Assertion SAI (cex) - mo GUI de xem phan vi du:"
            grep -E '^cex' "$out/properties.txt" | sed 's/^/  /' || true
            echo "Chua ket luan (undetermined):"
            grep -E '^undetermined' "$out/properties.txt" | sed 's/^/  /' || true
        fi
        echo
        echo "Loi Jasper:"
        grep -E '^\[?ERROR' "$out/jg.log" | head -n 20 | sed 's/^/  /' || true
    } > "$out/summary.txt"

    echo ""
    echo "================ JASPER ================"
    cat "$out/summary.txt"
    echo "========================================"
    echo "Log      : $out/jg.log"
    echo "Ket qua  : $out/properties.txt"
    echo "Xem GUI  : jg -proj $out/jgproject   (hoac: jg $out/jg_fpv.tcl)"

    [ "$rc" -eq 0 ] || { echo "Jasper thoat voi ma $rc"; return 1; }
    ! grep -q '^cex' "$out/properties.txt" 2>/dev/null && ! grep -qE '^\[?ERROR' "$out/jg.log"
}

# -----------------------------------------------------------------------------
# 3. Code coverage: mo phong Xcelium (COVERAGE=1) roi gop bang IMC
# -----------------------------------------------------------------------------
run_sim_cov() {
    find_tool xrun "$XCELIUM_HOME" || die "khong tim thay xrun. Chay lai voi XCELIUM_HOME=/duong/dan/XCELIUMxxxx"
    echo "INFO: COVERAGE=1 SVA=1 bash $TB/scripts/simulation.sh"
    COVERAGE=1 SVA=1 bash "$TB/scripts/simulation.sh"
    # FAIL o mo phong van gop coverage, nhung bao lai o ma tra ve
}

run_imc() {
    find_tool imc "$XCELIUM_HOME" || die "khong tim thay imc. Chay lai voi XCELIUM_HOME=/duong/dan/XCELIUMxxxx"
    echo "INFO: imc = $(command -v imc)"

    # moi test co coverage = 1 thu muc chua file .ucd (covworkdir/scope/<test>)
    local runs=() d t
    while IFS= read -r d; do
        t=$(basename "$d")
        if [ -n "${IMC_TESTS:-}" ] && [[ " $IMC_TESTS " != *" $t "* ]]; then continue; fi
        runs+=("$ROOT/$d")
    done < <(find "$COV_DIR" -name '*.ucd' -printf '%h\n' 2>/dev/null | sort -u)
    [ "${#runs[@]}" -gt 0 ] || die "khong co du lieu coverage trong $COV_DIR. Chay truoc: bash $0 cov"

    rm -rf "$IMC_OUT"
    mkdir -p "$IMC_OUT"
    echo "INFO: gop ${#runs[@]} test:"
    printf '       %s\n' "${runs[@]##*/}"

    cat > "$IMC_OUT/imc_merge.tcl" <<EOF
# Sinh tu dong boi run_cadence.sh - gop va bao cao code coverage
# union_all: moi test co testbench (model) rieng
if {[catch {merge ${runs[*]} -out $ROOT/$IMC_OUT/merged -overwrite -initial_model union_all} m]} {
    puts "IMC_ERROR merge: \$m"; exit
}
load -run $ROOT/$IMC_OUT/merged
if {[catch {report -summary -metrics all -out $ROOT/$IMC_OUT/summary.txt -overwrite} m]} {
    puts "IMC_WARN report -out: \$m (in ra log thay the)"
    report -summary
}
if {[catch {report_metrics -out $ROOT/$IMC_OUT/html -overwrite -detail} m]} {
    puts "IMC_WARN html: \$m"
}
exit
EOF
    echo "INFO: imc -batch -exec $IMC_OUT/imc_merge.tcl  (log: $IMC_OUT/imc.log)"
    imc -batch -exec "$IMC_OUT/imc_merge.tcl" < /dev/null > "$IMC_OUT/imc.log" 2>&1
    local rc=$?

    echo ""
    echo "================ IMC ================"
    if [ -s "$IMC_OUT/summary.txt" ]; then
        cat "$IMC_OUT/summary.txt"
    else
        sed -n '/Summary/,$p' "$IMC_OUT/imc.log" | head -n 60
    fi
    grep -E 'IMC_(ERROR|WARN)|\*E,' "$IMC_OUT/imc.log" | sed 's/^/  /'
    echo "====================================="
    echo "Log     : $IMC_OUT/imc.log"
    echo "Merged  : $IMC_OUT/merged   (xem GUI: imc -load $IMC_OUT/merged)"
    [ -d "$IMC_OUT/html" ] && echo "HTML    : $IMC_OUT/html/index.html"

    [ "$rc" -eq 0 ] && ! grep -qE 'IMC_ERROR|\*E,' "$IMC_OUT/imc.log"
}

# -----------------------------------------------------------------------------
# 4. Chon che do
# -----------------------------------------------------------------------------
case "$MODE" in
    jasper) run_jasper ;;
    imc)    run_imc ;;
    cov)    run_sim_cov; sim_rc=$?; run_imc && [ "$sim_rc" -eq 0 ] ;;
    all)    run_jasper; jg_rc=$?
            run_sim_cov; sim_rc=$?
            run_imc && [ "$jg_rc" -eq 0 ] && [ "$sim_rc" -eq 0 ] ;;
    clean)  rm -rf "$FV_OUT_BASE" "$IMC_OUT"; echo "Da xoa $FV_OUT_BASE va $IMC_OUT" ;;
    *)      usage ;;
esac
