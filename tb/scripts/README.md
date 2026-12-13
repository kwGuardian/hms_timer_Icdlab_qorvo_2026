# verify/testbench/scripts/ — hướng dẫn chạy mô phỏng HMS Timer

| File | Làm gì |
|---|---|
| `simulation.sh` | Chạy mô phỏng bằng Xcelium: từng test, tất cả, hoặc ngẫu nhiên nhiều seed |
| `read_coverage.py` | Đọc / gộp functional coverage (81 bin) từ log |
| `update_test_plan.py` | Đọc log → cập nhật `Doc/doc_code/doc_verification/HMS_Timer_Test_Plan.xlsx` |

## 1. Chuẩn bị (server Linux)

```bash
# nạp môi trường Cadence theo hướng dẫn của server, kiểm tra:
which xrun          # phải có
python3 --version   # cần cho coverage và test plan
cd <đường_dẫn>/code # MỌI LỆNH DƯỚI ĐÂY CHẠY TỪ THƯ MỤC code/
```

## 2. Chạy

```bash
bash verify/testbench/scripts/simulation.sh list               # xem danh sách test
bash verify/testbench/scripts/simulation.sh                    # chạy tất cả test (trừ random)
bash verify/testbench/scripts/simulation.sh clock fsm          # chỉ chạy các test chọn
bash verify/testbench/scripts/simulation.sh random             # ngẫu nhiên: 20 seed x 300 thao tác (mặc định)
bash verify/testbench/scripts/simulation.sh random 30 300      # 30 seed x 300 thao tác
COVERAGE=1 bash verify/testbench/scripts/simulation.sh         # thêm code coverage -> verify/testbench/sim/cov/xcelium
simvision verify/testbench/sim/waves/hms_wave.shm              # xem wave (sau khi chạy test "wave")
```

Danh sách test (theo nhóm chức năng):

| Nhóm | Test | Kiểm khối |
|---|---|---|
| Tạo nhịp thời gian | `clock` | clock_divider (tham số 4/3 và cấu hình sản phẩm 1000×1000) |
| Xử lý nút bấm | `button` | synchronizer, debounce_filter, edge_detector, double_click |
| | `button_top` | button_conditioning_unit (4 khối trên nối lại) |
| Điều khiển chế độ | `fsm` | fsm |
| | `timeout` | timeout_5s_counter |
| Dữ liệu thời gian | `timer` | edit_value, controller, mux2_1 (timer_counter) |
| | `background` | background_counter |
| Hệ thống (TOP) | `system` | hms_timer — TB gốc |
| | `spec` | hms_timer theo spec + monitor A1–A6 |
| | `wave` | hms_timer black-box + mô hình tham chiếu + 81 bin coverage + waveform |
| | `random` | hms_timer ngẫu nhiên có ràng buộc, nhiều seed, gộp coverage |

## 3. Đọc kết quả

Màn hình in mỗi test một dòng:
```
clock       PASS
button      PASS
...
Logs: verify/testbench/sim/logs/xcelium/run_<ngày>_<pid>
```
* `PASS` = log có `SUMMARY ... errors=0`, không có dòng `FAIL`, không có lỗi `*E`/`*F` của Xcelium.
* Script trả **exit 0** nếu tất cả PASS, **exit 1** nếu có test FAIL hoặc gõ sai tên test.
* Log chi tiết: `verify/testbench/sim/logs/xcelium/run_<ngày>_<pid>/<filelist>.log`
  (random: `verify/testbench/sim/logs/xcelium/rand_<ngày>_<pid>/seed_<n>.log` và `coverage_summary.txt`).

## 4. Kết quả chuẩn — mỗi lần chạy phải ra ĐÚNG các số này

Mô phỏng là tất định (không phụ thuộc thời gian thực, random dùng seed cố định), nên
**cùng RTL + cùng TB thì số check phải giống hệt từng con số**. Số khác = RTL hoặc TB đã đổi.

| Test | Log | Kết quả chuẩn |
|---|---|---|
| `clock` | 01_Clock_divider.log | `SUMMARY: checks=2318 errors=0`, có dòng `CASE_RESULT CLK-06 PASS checks=2006` ¹ |
| `button` | 02_Button.log | `SUMMARY checks=1801 errors=0` — 28 case PASS |
| `fsm` | 03_FSM.log | `SUMMARY checks=20 errors=0` — 11 case PASS |
| `timeout` | 04_Timeout.log | `SUMMARY checks=113 errors=0` — 12 case PASS |
| `timer` | 05_Timer_counter.log | `SUMMARY checks=95 errors=0` — 28 case PASS |
| `background` | 06_Background.log | `SUMMARY checks=9 errors=0` — 9 case PASS |
| `system` | 07_System.log | `SUMMARY checks=52 errors=0` — 10 case PASS |
| `button_top` | 08_Button_top.log | `SUMMARY checks=5222 errors=0` — 3 case PASS |
| `spec` | 09_System_spec.log | `SUMMARY checks=49 errors=0` — 10 case PASS; `SYS-11 timeout duration = 23750 clk`; `SYS-19 ... = 23552 clk` |
| `wave` | 11_Wave.log | `SUMMARY checks=63 errors=0`; `SCOREBOARD compares=14290 mismatches=0`; `COVER total=81 covered=81 holes=0 (100%)` |
| `random` (20 × 300) | seed_1..20.log | mọi seed PASS; tổng `compares` = 1 119 451, `mismatches` = 0; coverage riêng từng seed 1..20 = `80 79 79 76 80 77 77 78 79 77 79 77 76 76 78 77 78 76 77 80`; gộp ≥2 lần đạt 100% từ seed 3 |

¹ Số của `clock` đã tính cả case CLK-06 (cấu hình thật 1000 × 1000), đã xác nhận trên Xcelium ngày 10/11/2026 (`run_20261110_021500_2349214`). Log cũ trước khi có CLK-06 ghi `checks=312`.
Các số còn lại lấy từ log Xcelium 25.09 ngày 09/11/2026.

So nhanh với bảng trên:
```bash
R=verify/testbench/sim/logs/xcelium/run_<ngày>_<pid>           # thư mục vừa chạy
for f in $R/*.log; do printf '%-22s %s\n' "$(basename $f)" "$(grep -E '^ *SUMMARY' $f | tail -1)"; done
grep -h -E 'SCOREBOARD|COVER total' $R/11_Wave.log
```

Random — so từng seed:
```bash
D=verify/testbench/sim/logs/xcelium/rand_<ngày>_<pid>
for s in $(seq 1 20); do grep -oE 'covered=[0-9]+' $D/seed_$s.log; done | tr '\n' ' '; echo
cat $D/coverage_summary.txt
```

## 5. Khi có test FAIL

1. Mở log của test đó, tìm dòng `FAIL` đầu tiên (có thời điểm và tên case).
2. Random FAIL → chạy lại đúng seed đó và ghi wave:
   ```bash
   xrun -64bit -nolog -R -xmlibdirname verify/testbench/sim/logs/xcelium/rand_<ngày>_<pid>/lib +SEED=<n> +N_OPS=300 +WAVE
   # -> verify/testbench/sim/waves/hms_rand.vcd
   ```
3. Lỗi `*E`/`*F` của Xcelium (biên dịch): xem đầu log; thường do thiếu file trong `verify/testbench/filelists/<tên>.f`.

## 6. Coverage

```bash
python3 -I verify/testbench/scripts/read_coverage.py $R/11_Wave.log                          # coverage test wave
python3 -I verify/testbench/scripts/read_coverage.py --curve --at-least 2 $D/seed_*.log      # gộp random, đường cong
python3 -I verify/testbench/scripts/read_coverage.py --at-least 10 $D/seed_*.log             # ngưỡng khắt khe
```
`--at-least N`: bin chỉ tính "đã phủ" khi trúng ≥ N lần. `--target P`: exit 1 nếu < P%.

## 7. Cập nhật test plan

```bash
python3 -I verify/testbench/scripts/update_test_plan.py \
    ../Doc/doc_code/doc_verification/HMS_Timer_Test_Plan_base_20261028.xlsx \
    ../Doc/doc_code/doc_verification/HMS_Timer_Test_Plan.xlsx \
    $R $D
```
Tham số: plan gốc làm nền · plan xuất ra · thư mục `run_*` · (tùy chọn) thư mục `rand_*`.
Kết quả chuẩn: **120 case, 120 PASS** (thiếu log nào thì case đó ghi "CHƯA CHẠY").
