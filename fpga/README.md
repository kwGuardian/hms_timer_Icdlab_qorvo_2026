# Nạp HMS Timer lên kit Altera DE2-70

FPGA: **Cyclone II EP2C70F896C6**. Cần **Quartus II 13.0 SP1** (bản cuối hỗ trợ Cyclone II), có cài thêm device Cyclone II và driver USB-Blaster.

## Các file

| File | Vai trò |
|---|---|
| `hms_timer_de2_70_top.v` | Wrapper: nối `hms_timer` với clock, KEY, LED, 7-seg của kit (không sửa RTL gốc) |
| `hms_timer_de2_70.qpf` | Project Quartus |
| `hms_timer_de2_70.qsf` | Device, danh sách RTL (`../../rtl/...`), gán chân theo DE2-70 User Manual |
| `hms_timer_de2_70.sdc` | Ràng buộc timing: CLK_50 = 50 MHz |
| `build.bat` | Biên dịch bằng dòng lệnh → `output_files/*.sof`, `*.pof` |
| `program.bat` | Nạp bitstream (JTAG mặc định, `program.bat as` để nạp EPCS16) |

## Clock

Kit có 50 MHz, còn spec dùng 1 MHz. Wrapper chỉ đổi tham số `P_DIV_1KHZ = 50000` (50 MHz / 50000 = 1 kHz, sau đó chia 1000 được 1 Hz). Debounce 10 ms và nhấn đúp 300 ms giữ nguyên.

## Sơ đồ chân sử dụng

| Kit | Tín hiệu | Ghi chú |
|---|---|---|
| KEY0 | `rst_n` | nhấn = reset |
| KEY3 | `sel_in` | **nhấn đúp** = vào chỉnh giờ; nhấn đơn = chuyển giờ → phút → giây → thoát |
| KEY2 | `up_in` | tăng |
| KEY1 | `down_in` | giảm |
| HEX5 HEX4 . HEX3 HEX2 . HEX1 HEX0 | HH.MM.SS | HEX7, HEX6 tắt |
| LEDR[16:12] / [11:6] / [5:0] | h / m / s nhị phân | |
| LEDG[3:0] | KEY đang nhấn | |
| LEDG8 | nhấp nháy theo giây | LED giữa cụm 7-seg |

KEY trên kit tích cực mức thấp, wrapper đã đảo cho `sel/up/down` (RTL cần mức cao).

## Cách 1: dùng giao diện Quartus

1. File → Open Project → `hms_timer_de2_70.qpf`
2. Processing → Start Compilation
3. Tools → Programmer → Hardware Setup: chọn **USB-Blaster**
   - **JTAG** (mất khi tắt nguồn): công tắc RUN/PROG ở **RUN**, mode JTAG, Add File `output_files/hms_timer_de2_70.sof`, tick *Program/Configure* → Start
   - **AS** (giữ sau khi tắt nguồn): công tắc ở **PROG**, mode *Active Serial Programming*, file `.pof`, Start; xong gạt về RUN và tắt/bật nguồn kit

## Cách 2: dòng lệnh

Thêm `C:\altera\13.0sp1\quartus\bin64` vào PATH (sửa theo chỗ bạn cài), rồi:

```bat
build.bat
program.bat        :: JTAG (.sof)
program.bat as     :: AS   (.pof -> EPCS16)
```

## Kiểm tra trên kit

1. Nhấn KEY0: màn hình về `00.00.00`, giây bắt đầu đếm và LEDG8 nhấp nháy.
2. Nhấn đúp KEY3: vào chỉnh giờ. KEY2/KEY1 tăng/giảm, KEY3 chuyển sang phút, rồi giây, rồi thoát.
3. Để yên 5 s khi đang chỉnh: tự thoát về chế độ thường (timeout).

Lưu ý: `current_state` không phải cổng ra của `hms_timer`, nên kit không có đèn báo đang chỉnh trường nào.
