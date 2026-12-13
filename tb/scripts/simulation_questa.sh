#!/usr/bin/env bash
# =============================================================================
# simulation_questa.sh - chay mo phong HMS Timer bang Siemens QuestaSim
#   Cung danh sach test, cung cach goi, cung dinh dang log voi simulation.sh (Xcelium)
#   -> read_coverage.py / update_test_plan.py doc duoc log cua ca hai.
#
#   bash verify/testbench/scripts/simulation_questa.sh                   chay tat ca test (tru random)
#   bash verify/testbench/scripts/simulation_questa.sh timer spec        chay cac test chon theo ten
#   bash verify/testbench/scripts/simulation_questa.sh random [N] [OPS]  N seed (mac dinh 20) x OPS thao tac (300) + gop coverage
#   bash verify/testbench/scripts/simulation_questa.sh lint              vlog -lint cho toan bo RTL
#   bash verify/testbench/scripts/simulation_questa.sh list              liet ke test
#
#   SVA=0       tat checker SVA (mac dinh SVA=1: verify/testbench/sva gan vao RTL bang bind)
#   COVERAGE=1  them code coverage cho RTL (statement, branch, condition, expression,
#               FSM, toggle) -> moi test 1 UCDB, gop lai, bao cao text + HTML
#
# Log: verify/testbench/sim/logs/questa/run_<ngay>_<pid>/<filelist>.log   (da bo tien to "# " cua Questa)
#      verify/testbench/sim/logs/questa/run_<ngay>_<pid>/cov/             (COVERAGE=1)
#      verify/testbench/sim/logs/questa/rand_<ngay>_<pid>/seed_<n>.log (+ coverage_summary.txt, cov/)
# =============================================================================
set -u
cd "$(dirname "$0")/../../.." || exit 2               # thu muc code/ (script o code/verify/testbench/scripts)

# -----------------------------------------------------------------------------
# DANH SACH TEST - giu GIONG simulation.sh
#   ten        filelist           module TB top          khoi duoc kiem
# -----------------------------------------------------------------------------
TESTS=(
"clock       01_Clock_divider   tb_clock_divider       clock_divider: tick 1 kHz / 1 Hz, reset, cau hinh 1000x1000"
"button      02_Button          tb_button              synchronizer, debounce_filter, edge_detector, double_click"
"button_top  08_Button_top      tb_button_top          button_conditioning_unit (4 khoi tren noi lai)"
"fsm         03_FSM             tb_fsm                 fsm: NORMAL / SET_HOUR / SET_MIN / SET_SEC"
"timeout     04_Timeout         tb_timeout_5s_counter  timeout_5s_counter: het han sau 5-6 s"
"timer       05_Timer_counter   tb_timer_counter       edit_value, controller, mux2_1 (timer_counter)"
"background  06_Background      tb_background_counter  background_counter: dem gio nen, nho, quay vong"
"system      07_System          tb_hms_counter         TOP: TB goc"
"spec        09_System_spec     tb_hms_spec            TOP theo spec + monitor A1-A6"
"wave        11_Wave            tb_hms_wave            TOP black-box + mo hinh + 81 bin coverage + waveform (VCD)"
)

SVA="${SVA:-1}"
COV="${COVERAGE:-0}"
COVSPEC='bcesft'          # b=branch c=condition e=expression s=statement f=FSM t=toggle

case "${1:-all}" in
    list)   printf '%s\n' "${TESTS[@]}"
            echo 'random      12_Random          tb_hms_rand            TOP ngau nhien nhieu seed (+SEED, +N_OPS)'
            exit 0 ;;
esac

for t in vlib vlog vopt vsim vcover; do
    command -v "$t" >/dev/null 2>&1 || { echo "Can nap moi truong QuestaSim (khong thay $t)." >&2; exit 2; }
done
stamp="$(date +%Y%m%d_%H%M%S)_$$"
mkdir -p verify/testbench/sim/waves verify/testbench/sim/cov

# Questa in transcript voi tien to "# " -> bo di de log giong Xcelium
clean() { sed -E 's/^# ?//'; }

# ket luan 1 log: PASS neu co SUMMARY errors=0, khong co FAIL, khong co ** Error / ** Fatal
# (loi bien dich, loi elaborate va assertion SVA that bai deu in "** Error")
verdict() {
    local err
    err=$(sed -nE 's/^ *SUMMARY:? +checks=[0-9]+ +errors=([0-9]+).*/\1/p' "$1" | tail -n 1)
    if [ -n "$err" ] && [ "$err" -eq 0 ] && ! grep -Eq '^\*\* (Error|Fatal)|(^| )FAIL([ :]|$)' "$1"; then
        echo PASS
    else
        echo FAIL
    fi
}

lines() { tr -d '\r' < "$1" | grep -Ev '^[[:space:]]*(//.*)?$'; }   # filelist -> file, bo dong trong/ghi chu

# build <lib> <filelist> <top> [vopt_acc]  -> thiet ke toi uu "opt" trong <lib>
#   RTL bien dich rieng (chi RTL co +cover), roi SVA, roi TB -> TB/mo hinh khong vao code coverage.
build() {
    local lib="$1" fl="verify/testbench/filelists/$2.f" top="$3" acc="${4:-}" rtl tb covo='' tops="$3" f
    rtl=$(lines "$fl" | grep -E '^rtl/')
    tb=$(lines "$fl" | grep -Ev '^rtl/')
    if [ "$SVA" = 1 ]; then
        # them RTL chua co trong filelist de moi bind deu tim thay module dich
        for f in $(find rtl -name '*.v' | sort); do
            printf '%s\n' "$rtl" | grep -qxF "$f" || rtl="$rtl $f"
        done
        tops="$top hms_sva_bind"
    fi
    [ "$COV" = 1 ] && covo="+cover=$COVSPEC"
    rm -rf "$lib"
    mkdir -p "$(dirname "$lib")"
    vlib "$lib"                                                                  || return 1
    # shellcheck disable=SC2086
    vlog -work "$lib" -timescale 1ns/1ps $covo $rtl                             || return 1
    if [ "$SVA" = 1 ]; then
        # shellcheck disable=SC2046
        vlog -work "$lib" -sv -timescale 1ns/1ps $(lines verify/testbench/filelists/sva.f) || return 1
    fi
    # shellcheck disable=SC2086
    vlog -work "$lib" -timescale 1ns/1ps $tb                                    || return 1
    # shellcheck disable=SC2086
    vopt -work "$lib" $acc $tops -o opt                                          || return 1
}

# lenh Tcl cho vsim: chay het, (luu UCDB), thoat
sim_do() {                                            # [ucdb]
    if [ "$COV" = 1 ] && [ -n "${1:-}" ]; then
        echo "run -all; coverage save $1; quit -f"
    else
        echo "run -all; quit -f"
    fi
}

covflag() { [ "$COV" = 1 ] && echo '-coverage'; }

# gop UCDB va in bao cao code coverage
cov_report() {                                        # thu_muc (co ucdb/*.ucdb)
    local d="$1"
    ls "$d"/ucdb/*.ucdb >/dev/null 2>&1 || { echo "coverage: khong co UCDB trong $d/ucdb"; return 1; }
    vcover merge -out "$d/merged.ucdb" "$d"/ucdb/*.ucdb > "$d/merge.log" 2>&1 \
        || vcover merge "$d/merged.ucdb" "$d"/ucdb/*.ucdb > "$d/merge.log" 2>&1 \
        || { echo "coverage: loi gop UCDB (xem $d/merge.log)"; return 1; }
    vcover report -output "$d/summary.txt" "$d/merged.ucdb"                   > "$d/report.log" 2>&1
    vcover report -details -output "$d/details.txt" "$d/merged.ucdb"         >> "$d/report.log" 2>&1
    vcover report -html -output "$d/html" "$d/merged.ucdb"                   >> "$d/report.log" 2>&1 \
        || vcover report -html -htmldir "$d/html" "$d/merged.ucdb"           >> "$d/report.log" 2>&1
    echo "Code coverage: $d/summary.txt (chi tiet: details.txt, HTML: html/)"
}

run_test() {                                          # ten filelist top
    local log="$run_dir/$2.log" lib="$run_dir/lib/$1" acc=''
    [ "$1" = wave ] && acc='+acc'                     # $dumpvars can thay tin hieu -> giu quyen truy cap
    {
        build "$lib" "$2" "$3" "$acc" &&
        # shellcheck disable=SC2046
        vsim -c -lib "$lib" opt -onfinish stop $(covflag) -do "$(sim_do "$run_dir/cov/ucdb/$2.ucdb")"
    } 2>&1 | clean > "$log"
    printf '%-11s %s\n' "$1" "$(verdict "$log")"
}

run_random() {                                        # so_seed so_thao_tac
    local n="${1:-20}" ops="${2:-300}" dir="verify/testbench/sim/logs/questa/rand_$stamp" s
    mkdir -p "$dir/cov/ucdb"
    build "$dir/lib" 12_Random tb_hms_rand 2>&1 | clean > "$dir/compile.log"
    [ "${PIPESTATUS[0]}" -eq 0 ] || { echo 'random: loi bien dich (xem compile.log)'; return 1; }
    for ((s = 1; s <= n; s++)); do
        # shellcheck disable=SC2046
        vsim -c -lib "$dir/lib" opt -onfinish stop $(covflag) +SEED="$s" +N_OPS="$ops" \
             -do "$(sim_do "$dir/cov/ucdb/seed_$s.ucdb")" 2>&1 | clean > "$dir/seed_$s.log"
        printf 'random seed %-4s %s\n' "$s" "$(verdict "$dir/seed_$s.log")"
    done | tee "$dir/result.txt"
    # shellcheck disable=SC2046
    python3 -I verify/testbench/scripts/read_coverage.py --curve --at-least 2 $(ls "$dir"/seed_*.log | sort -V) \
        > "$dir/coverage_summary.txt"
    grep -E 'TONG|KET LUAN' "$dir/coverage_summary.txt"
    [ "$COV" = 1 ] && cov_report "$dir/cov"
    echo "Logs: $dir"
    ! grep -q FAIL "$dir/result.txt"
}

run_lint() {
    local dir="verify/testbench/sim/logs/questa/lint_$stamp" nw ne
    mkdir -p "$dir"
    vlib "$dir/lib" > /dev/null
    # shellcheck disable=SC2046
    vlog -work "$dir/lib" -lint -timescale 1ns/1ps $(find rtl -name '*.v' | sort) 2>&1 | clean > "$dir/lint.log"
    nw=$(grep -c '^\*\* Warning' "$dir/lint.log")
    ne=$(grep -cE '^\*\* (Error|Fatal)' "$dir/lint.log")
    echo "lint: $ne error, $nw warning  (xem $dir/lint.log)"
    [ "$ne" -eq 0 ]
}

case "${1:-all}" in
    random) shift; run_random "$@"; exit $? ;;
    lint)   run_lint; exit $? ;;
esac

run_dir="verify/testbench/sim/logs/questa/run_$stamp"
mkdir -p "$run_dir/cov/ucdb"
want=" ${*:-all} "
for t in "${TESTS[@]}"; do
    read -r name flist top _ <<< "$t"
    if [[ "$want" == *" all "* || "$want" == *" $name "* ]]; then
        run_test "$name" "$flist" "$top"
    fi
done | tee "$run_dir/result.txt"
[ -s "$run_dir/result.txt" ] || echo "Khong co test ten: $*  (xem: bash verify/testbench/scripts/simulation_questa.sh list)"
[ "$COV" = 1 ] && [ -s "$run_dir/result.txt" ] && cov_report "$run_dir/cov"
echo "SVA: $([ "$SVA" = 1 ] && echo bat || echo tat)   Logs: $run_dir"
[ -s "$run_dir/result.txt" ] && ! grep -q FAIL "$run_dir/result.txt"
