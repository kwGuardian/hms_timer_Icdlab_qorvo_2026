#!/usr/bin/env bash
# =============================================================================
# simulation.sh - chay mo phong HMS Timer bang Cadence Xcelium
#
#   bash verify/testbench/scripts/simulation.sh                   chay tat ca test (tru random)
#   bash verify/testbench/scripts/simulation.sh clock fsm         chay cac test chon theo ten
#   bash verify/testbench/scripts/simulation.sh random [N] [OPS]  N seed (mac dinh 20) x OPS thao tac (300) + gop coverage
#   bash verify/testbench/scripts/simulation.sh list              liet ke test
#   COVERAGE=1 bash verify/testbench/scripts/simulation.sh        them code coverage -> verify/testbench/sim/cov/xcelium
#   SVA=1 bash verify/testbench/scripts/simulation.sh             them checker SVA (verify/testbench/sva, gan bang bind)
#   (QuestaSim: dung verify/testbench/scripts/simulation_questa.sh - cung cach goi)
#
# Log: verify/testbench/sim/logs/xcelium/run_<ngay>_<pid>/<filelist>.log
#      verify/testbench/sim/logs/xcelium/rand_<ngay>_<pid>/seed_<n>.log (+ coverage_summary.txt)
# =============================================================================
set -u
cd "$(dirname "$0")/../../.." || exit 2               # thu muc code/ (script o code/verify/testbench/scripts)

# -----------------------------------------------------------------------------
# DANH SACH TEST theo nhom chuc nang
#   ten        filelist           module TB top          khoi duoc kiem
# -----------------------------------------------------------------------------
TESTS=(
# 1. Tao nhip thoi gian
"clock       01_Clock_divider   tb_clock_divider       clock_divider: tick 1 kHz / 1 Hz, reset, cau hinh 1000x1000"
# 2. Xu ly nut bam
"button      02_Button          tb_button              synchronizer, debounce_filter, edge_detector, double_click"
"button_top  08_Button_top      tb_button_top          button_conditioning_unit (4 khoi tren noi lai)"
# 3. Dieu khien che do
"fsm         03_FSM             tb_fsm                 fsm: NORMAL / SET_HOUR / SET_MIN / SET_SEC"
"timeout     04_Timeout         tb_timeout_5s_counter  timeout_5s_counter: het han sau 5-6 s"
# 4. Du lieu thoi gian
"timer       05_Timer_counter   tb_timer_counter       edit_value, controller, mux2_1 (timer_counter)"
"background  06_Background      tb_background_counter  background_counter: dem gio nen, nho, quay vong"
# 5. He thong hms_timer (TOP)
"system      07_System          tb_hms_counter         TOP: TB goc"
"spec        09_System_spec     tb_hms_spec            TOP theo spec + monitor A1-A6"
"wave        11_Wave            tb_hms_wave            TOP black-box + mo hinh + 81 bin coverage + waveform"
)
# random (12_Random / tb_hms_rand): TOP ngau nhien nhieu seed - chay rieng bang "random".

command -v xrun >/dev/null 2>&1 || { echo 'Can nap moi truong Xcelium (xrun).' >&2; exit 2; }
stamp="$(date +%Y%m%d_%H%M%S)_$$"
mkdir -p verify/testbench/sim/waves verify/testbench/sim/cov

# ket luan 1 log: PASS neu co SUMMARY errors=0, khong co FAIL, khong co loi *E/*F cua xrun
verdict() {
    local err
    err=$(sed -nE 's/^ *SUMMARY:? +checks=[0-9]+ +errors=([0-9]+).*/\1/p' "$1" | tail -n 1)
    if [ -n "$err" ] && [ "$err" -eq 0 ] && ! grep -Eq '\*[EF],|(^| )FAIL([ :]|$)' "$1"; then
        echo PASS
    else
        echo FAIL
    fi
}

# SVA=1: file can them = RTL chua co trong filelist (de moi bind deu co module dich)
#        + cac checker SVA (verify/testbench/filelists/sva.f); top thu hai hms_sva_bind
sva_opts() {                                          # filelist
    local f
    [ "${SVA:-0}" = 1 ] || return 0
    for f in $(find rtl -name '*.v' | sort); do
        tr -d '\r' < "verify/testbench/filelists/$1.f" | grep -qxF "$f" || printf '%s ' "$f"
    done
    printf '%s ' $(tr -d '\r' < verify/testbench/filelists/sva.f) -top hms_sva_bind
}

run_test() {                                          # ten filelist top
    local log="$run_dir/$2.log" opts=''
    mkdir -p "$run_dir/lib"                           # xrun chi tao duoc 1 cap thu muc lib
    [ "$1" = wave ] && opts='-access +r -define SHM'  # ghi verify/testbench/sim/waves/hms_wave.shm
    [ "${COVERAGE:-0}" = 1 ] && opts="$opts -coverage all -covoverwrite -covworkdir verify/testbench/sim/cov/xcelium -covtest $2"
    opts="$opts $(sva_opts "$2")"
    # shellcheck disable=SC2086
    xrun -64bit -timescale 1ns/1ps -nolog $opts -xmlibdirname "$run_dir/lib/$1" \
         -f "verify/testbench/filelists/$2.f" -top "$3" > "$log" 2>&1
    printf '%-11s %s\n' "$1" "$(verdict "$log")"
}

run_random() {                                        # so_seed so_thao_tac
    local n="${1:-20}" ops="${2:-300}" dir="verify/testbench/sim/logs/xcelium/rand_$stamp" s
    mkdir -p "$dir"
    # shellcheck disable=SC2046
    xrun -64bit -timescale 1ns/1ps -nolog -elaborate -xmlibdirname "$dir/lib" \
         -f verify/testbench/filelists/12_Random.f -top tb_hms_rand $(sva_opts 12_Random) > "$dir/compile.log" 2>&1 \
         || { echo 'random: loi bien dich (xem compile.log)'; return 1; }
    for ((s = 1; s <= n; s++)); do
        xrun -64bit -nolog -R -xmlibdirname "$dir/lib" +SEED="$s" +N_OPS="$ops" > "$dir/seed_$s.log" 2>&1
        printf 'random seed %-4s %s\n' "$s" "$(verdict "$dir/seed_$s.log")"
    done | tee "$dir/result.txt"
    # shellcheck disable=SC2046
    python3 -I verify/testbench/scripts/read_coverage.py --curve --at-least 2 $(ls "$dir"/seed_*.log | sort -V) \
        > "$dir/coverage_summary.txt"
    grep -E 'TONG|KET LUAN' "$dir/coverage_summary.txt"
    echo "Logs: $dir"
    ! grep -q FAIL "$dir/result.txt"
}

case "${1:-all}" in
    list)   printf '%s\n' "${TESTS[@]}"
            echo 'random      12_Random          tb_hms_rand            TOP ngau nhien nhieu seed (+SEED, +N_OPS)'
            exit 0 ;;
    random) shift; run_random "$@"; exit $? ;;
esac

run_dir="verify/testbench/sim/logs/xcelium/run_$stamp"
mkdir -p "$run_dir"
want=" ${*:-all} "
for t in "${TESTS[@]}"; do
    read -r name flist top _ <<< "$t"
    if [[ "$want" == *" all "* || "$want" == *" $name "* ]]; then
        run_test "$name" "$flist" "$top"
    fi
done | tee "$run_dir/result.txt"
[ -s "$run_dir/result.txt" ] || echo "Khong co test ten: $*  (xem: bash verify/testbench/scripts/simulation.sh list)"
echo "Logs: $run_dir"
[ -s "$run_dir/result.txt" ] && ! grep -q FAIL "$run_dir/result.txt"
