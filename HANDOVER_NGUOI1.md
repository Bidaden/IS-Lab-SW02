# Bàn Giao Lab 2 — Người 1 → Người 2

- **Môi trường thực hiện:** Ubuntu 24.04 (WSL2)
- **Phạm vi Người 1 đã hoàn thành:** Giai đoạn 0 (Setup môi trường), Giai đoạn 1 (ASLR & `pattern.c`), Giai đoạn 2 (`file_del.asm`)
- **Tài liệu kế hoạch gốc:** [Planning](./Planning)

---

## 1. Tóm tắt kết quả công việc đã làm

### Giai đoạn 0 — Setup môi trường
- Cài đặt đầy đủ công cụ: `zsh`, `gcc-multilib`, `nasm`, `gdb`, `git`, GDB-GEF.
- Tạo thư mục làm việc `~/lab2` và đưa vào đầy đủ 5 file nguồn: [aslr.c](./aslr.c), [pattern.c](./pattern.c), [vuln.c](./vuln.c), [file_del.asm](./file_del.asm), [ctf.c](./ctf.c).
- Ghi nhận sự khác biệt của Ubuntu 24.04 so với hướng dẫn gốc (Ubuntu 16.04):
  - Cần tắt ASLR (`sudo sysctl -w kernel.randomize_va_space=0`) và kiểm tra lại mỗi lần mở phiên WSL mới.
  - `gcc 13` mặc định bật PIE nên khi biên dịch cần bổ sung cờ `-no-pie`.

### Giai đoạn 1 — Phần chung (ASLR & Pattern)
- **Minh hoạ ASLR (`aslr.c`):**
  - Khi bật ASLR (`kernel.randomize_va_space=2`): địa chỉ biến `x` (stack) và `y` (heap) thay đổi qua 3 lần chạy liên tiếp.
  - Khi tắt ASLR (`kernel.randomize_va_space=0`): địa chỉ cố định hoàn toàn qua các lần chạy (`x: 0xffffce00`, `y: 0x5655a010`).
- **Tìm offset với `pattern.c`:**
  - Phân tích trong GDB tại lệnh ngay sau `strcpy` (`main+36`, địa chỉ `0x0804919a`).
  - Xác định `&buffer = 0xffffcdc0` (`ebp - 0x18`), `&pattern = 0xffffcdd0` (`ebp - 0x8`).
  - **Offset = `0x10` = 16 byte.**
  - Kiểm chứng chạy `pattern.out` cho kết quả `Correct pattern`.

### Giai đoạn 2 — Phần riêng Người 1 (`file_del.asm`)
- Phân tích mã nguồn gốc [file_del.asm](./file_del.asm): gọi trực tiếp syscall 32-bit `sys_unlink` (`eax = 10`, `int 0x80`) và `sys_exit` (`eax = 1`, `int 0x80`).
- Biên dịch (`nasm -f elf32`, `ld -m elf_i386`) và kiểm thử độc lập xoá `dummyfile` thành công.
- Cập nhật tên file mục tiêu thành `flag1.txt` (khớp với tên file được mở trong [ctf.c](./ctf.c)).
- Trích xuất chuỗi byte ra file `~/lab2/shellcode_delete_final.txt` và đếm đúng số byte thực tế: **36 byte**.

---

## 2. Thông tin bàn giao cho Người 2

| Hạng mục | Nội dung |
|---|---|
| Tên file mục tiêu (khớp `ctf.c`) | `flag1.txt` |
| File trích xuất (trên máy Người 1) | `~/lab2/shellcode_delete_final.txt` *(nhớ copy/đính kèm vào repo hoặc gửi riêng nếu cần)* |
| Độ dài thực tế | **36 byte** *(đếm theo số byte thực, không dùng trực tiếp `wc -c` vì `wc -c` đếm số ký tự ASCII bị gấp 4 lần)* |
| Cờ biên dịch khuyến nghị trên Ubuntu 24.04 | `-m32 -fno-stack-protector -z execstack -no-pie -mpreferred-stack-boundary=2` |

### Lưu ý kỹ thuật quan trọng trước khi tiếp tục Giai đoạn 3
1. **Phát hiện null byte (`0x00`) trong bản trích xuất hiện tại:**
   - Khi kiểm tra `shellcode_delete_final.txt`, bản trích xuất từ [file_del.asm](./file_del.asm) gốc hiện chứa các byte `0x00` (từ lệnh `mov eax, 10`, `mov eax, 1`, và byte kết thúc chuỗi `0`).
   - Do [ctf.c](./ctf.c) nhận đầu vào qua `argv[1]` và sao chép bằng `strcpy`, các hàm chuỗi C sẽ dừng ngay khi gặp byte `0x00`.
2. **Tham chiếu địa chỉ tĩnh (`mov ebx, _filename`):**
   - Trong [file_del.asm](./file_del.asm) gốc, lệnh `mov ebx, _filename` gắn với địa chỉ tĩnh của file thực thi độc lập `file_del`, không phải mã độc lập vị trí (position-independent).
   - Cần lưu ý và xử lý hai điểm này trước khi thực hiện bước kiểm thử cuối trên `ctf.out`.
3. **Lưu ý môi trường WSL2:**
   - Kiểm tra `cat /proc/sys/kernel/randomize_va_space` đảm bảo bằng `0` trước khi debug trên GDB.

---

## 3. Danh sách ảnh chụp đã chuẩn bị cho báo cáo Word chung

| STT | File ảnh | Nội dung | Trạng thái |
|---|---|---|---|
| 1 | [1.1_aslr_demo.png](./1.1_aslr_demo.png) | Minh hoạ bật/tắt ASLR với `aslr.out` | Đạt |
| 2 | [1.2a_pattern_gdb_stack.png](./1.2a_pattern_gdb_stack.png) | Trạng thái stack trong GDB sau `strcpy` (`pattern.out`) | Đạt |
| 3 | [1.2b_pattern_correct.png](./1.2b_pattern_correct.png) | Kết quả chạy `pattern.out` in `Correct pattern` | Đạt |
| 4 | [2.1_file_del_asm_goc.png](./2.1_file_del_asm_goc.png) | Mã nguồn gốc `file_del.asm` (`dummyfile`) | Đạt |
| 5 | [2.2_test_xoa_dummyfile.png](./2.2_test_xoa_dummyfile.png) | Build & kiểm thử xoá `dummyfile` thành công | Đạt |
| 6 | [2.4a_file_del_asm_flag1_co_nullbyte.png](./2.4a_file_del_asm_flag1_co_nullbyte.png) | Mã nguồn `file_del.asm` sau khi đổi sang `flag1.txt` | Ghi nhận bản ban đầu |
| 7 | [2.4b_shellcode_flag1_co_nullbyte.png](./2.4b_shellcode_flag1_co_nullbyte.png) | Trích xuất 36 byte & kiểm tra phát hiện null byte (`\x00`) | Ghi nhận bản ban đầu |

### Ảnh có thể chụp bổ sung khi hoàn thiện báo cáo Word
- Bảng disassembly `objdump -d file_del` và file `shellcode_delete.txt` (mục 2.3).
- Kiểm thử độc lập tạo/xoá `flag1.txt` và kết quả cuối sau khi xử lý xong vấn đề null byte (mục 2.4).

---

## 4. Xem nhanh ảnh đính kèm

### 1.1 Minh hoạ ASLR
![1.1 Minh hoạ ASLR](./1.1_aslr_demo.png)

### 1.2 Tìm offset với `pattern.c`
![1.2a Debug stack pattern.out](./1.2a_pattern_gdb_stack.png)
![1.2b Kết quả Correct pattern](./1.2b_pattern_correct.png)

### 2.1 – 2.2 Build & test `file_del.asm` bản gốc
![2.1 Code gốc file_del.asm](./2.1_file_del_asm_goc.png)
![2.2 Test xoá dummyfile](./2.2_test_xoa_dummyfile.png)

### 2.4 Đổi sang `flag1.txt` & kiểm tra byte trích xuất
![2.4a file_del.asm bản flag1.txt](./2.4a_file_del_asm_flag1_co_nullbyte.png)
![2.4b Trích xuất và kiểm tra null byte](./2.4b_shellcode_flag1_co_nullbyte.png)
