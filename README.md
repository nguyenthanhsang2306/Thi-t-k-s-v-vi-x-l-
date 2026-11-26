# Design Verification of an ARM Single-Cycle Processor (7-Instruction Subset)

> **Trường:** Đại học Quốc gia Hà Nội – Trường Đại học Công nghệ (UET)  
> **Học phần:** Thiết kế số và Vi xử lý (`2627I_ELT3290_3`) – Project cuối kỳ  
> **Sinh viên thực hiện:** Nguyễn Thanh Sang – **MSSV:** `24020628`

Môi trường kiểm chứng tự động (**Self-Checking SystemVerilog Verification Environment**) theo kiến trúc **Driver – Monitor – Reference Model – Scoreboard – Coverage** cho bộ xử lý **ARM Single-Cycle** (dựa trên *Digital Design and Computer Architecture – ARM Edition*, Chương 5–7), tương thích **ModelSim Intel FPGA Starter Edition 10.5b / 20.1**.

- **Tập lệnh kiểm chứng (7 lệnh):** `ADD`, `SUB`, `AND`, `ORR`, `LDR`, `STR`, `BEQ`
- **Chu kỳ xung nhịp mô phỏng:** `10 ns` (`100 MHz`, `timescale 1ns/1ps`), so sánh chặt bằng toán tử `===` / `!==` (bắt cả trạng thái `X`/`Z`) và có chốt chặn timeout chống treo CPU.

## Kết quả nghiệm thu tổng quát

| Hạng mục | Kết quả đạt được |
|---|---|
| **Scoreboard (Self-Checking)** | **114 / 114 checks PASS**, `0 FAIL` (`ALL TESTS PASSED`) |
| **Functional Coverage** | **100% PASS** (`5 / 5` nhóm tiêu chí đạt yêu cầu) |
| **Số kịch bản kiểm thử** | `6 / 6` test suites vượt qua hoàn toàn (tổng thời gian mô phỏng `1158 ns`) |

---

## 1. Cấu trúc thư mục dự án

```text
CLASS.TEAM/
├── project/                     # Mã nguồn RTL của CPU ARM Single-Cycle (DUT - 15 modules)
│   ├── top.sv                   # Top-level kết nối arm_core, imem và dmem
│   ├── arm.sv                   # Lõi CPU kết nối controller và datapath
│   ├── controller.sv            # Bộ điều khiển kết hợp decoder và condlogic
│   ├── decoder.sv               # Giải mã chính, ALU Decoder (FlagW) và PC Logic (PCS)
│   ├── condlogic.sv             # Thanh ghi cờ NZCV (flopenr) và khối kiểm tra 15 điều kiện (condcheck)
│   ├── datapath.sv              # Đường dữ liệu: PC, bộ cộng PC+4/PC+8, regfile, extend, ALU, các MUX
│   ├── alu.sv, regfile.sv, extend.sv
│   ├── adder.sv, mux2.sv, flopr.sv, flopenr.sv
│   └── imem.sv, dmem.sv         # Bộ nhớ lệnh (ROM) và bộ nhớ dữ liệu (RAM) 256 x 32-bit
├── testbench/                   # Môi trường kiểm chứng độc lập (SystemVerilog)
│   ├── tb_pkg.sv                # Định nghĩa gói dữ liệu mon_txn_t, exp_txn_t và phân loại 7 lệnh
│   ├── driver.sv                # Phát xung reset (cold & mid-run), nạp .hex vào IMEM/DMEM, chạy 6 suites
│   ├── monitor.sv               # Lấy mẫu 2 pha (Pre-NBA @ posedge clk & Post-NBA +1ns) không xung đột
│   ├── reference_model.sv       # Mô hình chuẩn độc lập tính trạng thái kỳ vọng (PC, RF, Flags, DMEM)
│   ├── scoreboard.sv            # Tự động đối chiếu thực tế (DUT) với kỳ vọng, xuất simulation.log
│   ├── coverage.sv              # Đo độ bao phủ chức năng 5 hạng mục, xuất coverage_summary.txt
│   ├── tb_top.sv                # Module testbench cao nhất (không có cổng vào/ra) nối DUT & Verification
│   ├── wave.do                  # Script cấu hình sẵn các nhóm tín hiệu trên cửa sổ Wave
│   ├── tests/                   # 6 chương trình kiểm thử (.asm hợp ngữ, .hex mã máy, *_dmem.hex dữ liệu)
│   └── results/                 # Kết quả xuất tự động: simulation.log, coverage_summary.txt, wave.wlf
├── run.do                       # Script Tcl tự động biên dịch và chạy toàn bộ mô phỏng từ đầu
├── README.md                    # Tài liệu hướng dẫn chạy lại dự án và đọc kết quả
└── NguyenThanhSang.pdf          # Báo cáo tổng kết Project cuối kỳ
```

---

## 2. Danh sách 6 bộ kịch bản kiểm thử (`testbench/tests/`)

| Bộ test | File chương trình | Mục tiêu & tình huống kiểm chứng chính | Số phép check |
|---|---|---|---|
| **TEST 1** | `test_add_sub.asm` / `.hex` | `ADD`, `SUB` (thanh ghi & immediate): toán hạng `0`, hai số bằng nhau, số âm/dương bù 2, giá trị biên (`0x7FFFFFFF`, `0x80000000`, `0xFFFFFFFF`) và cập nhật cờ `N, Z, C, V`. | **19 / 19 PASS** |
| **TEST 2** | `test_logic.asm` / `.hex` | `AND`, `ORR`: mẫu toàn `0`, toàn `1`, bit xen kẽ (`0xAAAAAAAA`, `0x55555555`), mặt nạ 1 bit đơn và bảo toàn cờ `C, V` khi `S = 1`. | **18 / 18 PASS** |
| **TEST 3** | `test_memory.asm` / `.hex` | `LDR`, `STR`: đọc/ghi nhiều địa chỉ word hợp lệ (`0x00..0xFC`), dữ liệu `0` và khác `0`, đọc lại ngay sau khi ghi (**RAW**) và ghi đè địa chỉ `0x20`. | **16 / 16 PASS** |
| **TEST 4** | `test_branch.asm` / `.hex` | `BEQ`: rẽ nhánh khi bằng nhau (**Taken**) và không bằng nhau (**Not-Taken**), nhảy tiến (**Forward**) và vòng lặp nhảy lùi (**Backward**, offset âm). | **27 / 27 PASS** |
| **TEST 5** | `test_integration.asm` / `.hex` | Chương trình tích hợp đủ **7/7 lệnh**, phụ thuộc dữ liệu nối tiếp giữa các lệnh, kết hợp `STR`/`LDR` (ghi/đọc kết quả cuối `7` tại `0x60`, `0x64`) và `BEQ` Taken/Not-Taken. | **16 / 16 PASS** |
| **TEST 6** | `test_reset_seq.asm` / `.hex` | Kiểm tra **Cold Reset** đầu chương trình, chạy liên tiếp 5 lệnh làm đổi `PC` và `Flags`, kích hoạt **Mid-Run Reset** giữa chừng đưa `PC = 0, Flags = 0000` rồi chạy lại tới `HALT`. | **18 / 18 PASS** |

---

## 3. Hướng dẫn chạy lại mô phỏng từ đầu (ModelSim 10.5b / 20.1)

> [!IMPORTANT]
> **Hai lưu ý trước khi chạy trên Windows:**
> 1. **Đường dẫn không dấu:** ModelSim 32-bit (`vsim.exe`) không hỗ trợ đường dẫn chứa ký tự tiếng Việt có dấu (sẽ báo `Error 23: Unable to change to directory path`). Vui lòng giải nén thư mục dự án ra đường dẫn **không dấu** (ví dụ: `C:\arm_verif\`).
> 2. **Đúng thư mục gốc:** Các tệp `.hex` được nạp bằng đường dẫn tương đối (`testbench/tests/...`), nên cần đứng tại thư mục gốc chứa file `run.do` khi chạy.

### Cách 1: Chạy giao diện đồ họa ModelSim GUI (Khuyên dùng)

1. Mở **ModelSim Intel FPGA Starter Edition**.
2. Chọn **File → Change Directory...** và trỏ tới thư mục gốc chứa `run.do` (hoặc gõ `cd C:/arm_verif` tại cửa sổ Transcript).
3. Tại cửa sổ **Transcript**, chạy lệnh:

   ```tcl
   do run.do
   ```

4. Script sẽ tự động tạo lại thư viện `work`, biên dịch đúng thứ tự toàn bộ `project/*.sv` và `testbench/*.sv`, nạp `work.tb_top`, thêm tín hiệu theo `testbench/wave.do` và chạy hết 6 bộ test.
5. Khi chạy xong, nếu ModelSim hiện hộp thoại **`Are you sure you want to finish?`**, hãy chọn **No** để giữ cửa sổ lại xem Waveform và Transcript (khi xem xong, gõ `quit -sim` để thoát phiên mô phỏng).

### Cách 2: Chạy tự động bằng dòng lệnh (Batch / CLI mode)

Mở **CMD / PowerShell** tại thư mục gốc chứa `run.do` và chạy:

```bat
vsim -c -do run.do
```

### Cách 3: Mở lại nhanh Waveform đã lưu sẵn

Sau khi chạy xong, toàn bộ dạng sóng đã được lưu vào `testbench/results/wave.wlf`. Có thể mở xem lại ngay mà không cần mô phỏng lại:

```bat
vsim -view testbench/results/wave.wlf -do testbench/wave.do
```

---

## 4. Đọc kết quả & Kiểm tra đầu ra: Thế nào là thành công?

Mô phỏng hoàn tất đúng đắn khi kiểm tra trên cửa sổ **Transcript** hoặc trong thư mục `testbench/results/` thấy đủ 3 bằng chứng sau:

1. **Trên Transcript và file `testbench/results/simulation.log`:**
   - Mọi chu kỳ kiểm tra đều in nhãn `[PASS]` (không xuất hiện dòng `[FAIL]` hay `MISMATCH` nào).
   - Cuối file xuất hiện bảng tổng kết của Scoreboard:
     ```text
     ================================================================================
     FINAL SCOREBOARD SUMMARY: total=114, pass=114, fail=0 -> ALL TESTS PASSED
     ================================================================================
     ```
2. **Trong file `testbench/results/coverage_summary.txt`:**
   - Cả 5 hạng mục (*Instruction 7/7*, *Branch Taken/Not-Taken*, *Memory R/W/Overwrite/RAW*, *Operand Edge Cases*, *Integration & Mid-Run Reset*) đều báo `PASS`:
     ```text
     OVERALL COVERAGE STATUS : 100% PASS (5/5 categories satisfied)
     ```
3. **Trên cửa sổ Wave (`wave.wlf` + `testbench/wave.do`):**
   - Các nhóm tín hiệu được gom sẵn rõ ràng: *Clock & Reset*, *Instruction Fetch (PC/Instr/NextPC)*, *Controller & Flags*, *Datapath & ALU*, *Data Memory* và *Verification Status*.

---

## 5. Lỗi thường gặp & Cách xử lý nhanh

| Hiện tượng | Nguyên nhân thường gặp | Cách xử lý |
|---|---|---|
| `Error 23: Unable to change to directory path` | Đường dẫn chứa dấu tiếng Việt / ký tự Unicode | Di chuyển thư mục dự án sang đường dẫn không dấu (ví dụ `C:\arm_verif\`) rồi chạy lại. |
| Không nạp được file `.hex` (`Failed to open readmem file`) | Chạy `vsim` từ sai thư mục làm việc | Gõ `pwd` trong Transcript để kiểm tra; dùng `cd <thư_mục_chứa_run.do>` rồi chạy lại `do run.do`. |
| ModelSim hỏi thoát ngay khi vừa chạy xong GUI | Lệnh `$finish` ở cuối `tb_top.sv` báo hoàn tất mô phỏng | Chọn **No** ở hộp thoại xác nhận để giữ cửa sổ xem Waveform; gõ `quit -sim` khi muốn đóng. |
| Báo `[FAIL] Timeout` hoặc `[FAIL] ... MISMATCH` | Lỗi khi thử tiêm bug (Bug Injection) vào RTL hoặc sửa file `.hex` | Xem dòng `[FAIL]` đầu tiên trong `simulation.log` (chỉ rõ `PC`, tín hiệu `dut` khác `exp` ở đâu) kết hợp tra cứu trên cửa sổ Wave tại mốc thời gian tương ứng. |
