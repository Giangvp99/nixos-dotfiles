# Hiệu năng Quickshell trên j4n9-boxes

Ngày 16/12/2026, Quickshell 0.3.1. Số liệu gốc nằm trong
[boxes-before.json](measurements/boxes-before.json) và
[boxes-after.json](measurements/boxes-after.json). Không suy rộng sang Proxmox.

## Chạy lại từ dots/quickshell

```sh
qs list
python3 tests/benchmark-performance.py PID
HARNESS=MetricsRegression.inc sh tests/run-performance.sh
sh tests/run-performance.sh
```

Thay PID bằng PID shell thật. Python đọc /proc mỗi giây trong ba cửa sổ
60 giây. CPU tính theo một lõi, P95 theo hạng gần nhất. Bộ nhớ (KiB), số
thread và fd dùng trung vị. Context switch tính chênh lệch của luồng chính.

Script shell cần qs, dbus-run-session và timeout. Có thể truyền thư mục
Quickshell khác làm đối số đầu để so sánh. Mỗi lượt dùng bản sao tạm,
Qt offscreen, software renderer và bus riêng. Cảnh báo thiếu PipeWire và
Hyprland là dự kiến. Bài này đo vòng đời DashboardContent trong Loader,
không đo tốc độ dựng PanelWindow thật. Kiểm tra log có PASS cho regression
hoặc DONE 100 cho benchmark. Không chạy trong flake check.

## Kết quả

| Tác vụ | Trước | Sau |
|---|---:|---:|
| Mẫu CPU, RAM và mạng trong 180 giây | 90 | 90 |
| Lần khởi chạy dò cảm biến, gồm khởi tạo | 4 | 3 |
| Chu kỳ dò cuối trên VM không cảm biến | 60 s | 300 s |
| 10.000 lượt cập nhật lịch sử | 319 ms | 156 ms |
| Chu kỳ tạo và hủy DashboardContent | 100 | 100 |
| CPU trung bình ba cửa sổ desktop | 1,262% | 1,226% |

Khi không có cảm biến, chờ 60, 120 rồi 300 giây. Tần suất ổn định giảm từ
60 xuống 12 lần/giờ, suy ra từ chu kỳ. Cảm biến mới có thể chờ tới 5 phút.
Khi có cảm biến, dò mỗi phút và đọc mỗi 5 giây. Dùng đường dẫn thủ công
hoặc tắt widget sẽ không tự dò. Lịch sử giữ 90 điểm theo thời gian, tái sử
dụng định dạng JSON. Regression kiểm tra khôi phục qua attachHistory.

Private Dirty gần các mốc 25/50/75/100 chu kỳ có dao động do lấy mẫu mỗi
2 giây, không tăng liên tục qua cả bốn mốc. Các mẫu không đồng bộ với thời
điểm đóng nên không dùng để kết luận về rò rỉ dài hạn.

Cả ba cửa sổ desktop đều có 15 thread và 55 fd. Trung vị PSS tăng từ
25.328 lên 82.314 KiB khi so phiên cũ với phiên vừa reload. Các harness
chạy chồng một phần với phép đo, ảnh hưởng phân bổ bộ nhớ dùng chung.
Đối chứng hai System Monitor chạy đồng thời 65 giây, trung vị 25 mẫu cuối
là 29.925 và 29.903 KiB. Không có bằng chứng tiết kiệm RAM toàn desktop.

Launcher giữ nguyên mã. Mỗi lượt đo 100 nhóm, mỗi nhóm gồm 6 truy vấn trên
300 ứng dụng giả lập. P95 lần dài là 10 và 32 ms, kết quả tìm kiếm giống nhau.
Bản thử tối ưu tìm kiếm có P95 22 ms và đã bị loại.

## Đối chứng sau reload

Cùng PID 2738, lần lượt nạp bản gốc và bản cuối, chờ 15 giây rồi đo 60
giây mỗi bản. CPU 1,187% → 1,172%, PSS 107.173 → 93.952 KiB, Private Dirty
47.452 → 34.232 KiB. Không vượt ngưỡng tăng 0,2 điểm CPU hay 5% PSS ở lần
đối chứng này. Chỉ có một cặp đo cùng điều kiện sau reload.

Chạy xen kẽ gốc, cuối, cuối, gốc, gốc, cuối với cùng hàm benchmark, gọi
sau 800 ms và thoát trước vòng Dashboard. P95 tìm kiếm trung vị 32 ms ở
cả hai bản. Thời gian trung vị cho 10.000 lượt cập nhật lịch sử giảm từ
415 xuống 99 ms. Đây là phép đo hàm riêng, không phải độ trễ toàn desktop.
