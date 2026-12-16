# Sao lưu thủ công trên j4n9-boxes

Sau khi kích hoạt cấu hình Boxes, chạy lần lượt

```sh
nixosctl backup-init
nixosctl backup
nixosctl backup-list
nixosctl backup-check
```

Lệnh đầu tạo kho Restic mã hóa tại `/var/backups/restic/nixos` và mật khẩu
ngẫu nhiên tại `/var/lib/nixos-backup/password` (root, 0600). Chạy lại sẽ
kiểm tra kho hiện có. Giữ một bản mật khẩu trong kho bí mật ngoại tuyến
riêng. Nếu mất file, khôi phục đúng mật khẩu với quyền root và chế độ 0600.
Không tạo mật khẩu mới cho kho cũ. Không lưu mật khẩu trong Git.

Lệnh backup chạy `restic-backups-nixos.service`. Xem lỗi bằng
`sudo journalctl -u restic-backups-nixos.service -b`. Không có timer hoặc
lịch xóa snapshot. Theo dõi dung lượng bằng `df -h /var`. Kho cùng ổ đĩa
không bảo vệ khi mất máy hoặc hỏng ổ.

Nguồn là toàn bộ /etc/nixos, gồm .git, dots, secrets đã mã hóa và cả file
chưa commit hoặc bị Git bỏ qua. Loại trừ result, result-*, .aws, .codex
và .agents tại gốc. Symlink được giữ nguyên. Dừng chỉnh sửa và thao tác Git
trong lúc sao lưu. Home và khóa age ngoài repository cần sao lưu riêng.

## Khôi phục

```sh
nixosctl backup-list
nixosctl backup-restore latest
# Hoặc thay latest bằng ID lấy từ danh sách
```

Restic kiểm tra nội dung bằng --verify. Chỉ dùng kết quả khi lệnh thành công.
Thay biến dưới đây bằng thư mục thực tế lệnh đã in ra.

```sh
src=/var/tmp/nixos-restore.XXXXXXXX/etc/nixos
sudo diff -ru "$src/dots/hypr" /etc/nixos/dots/hypr
sudo diff -ru "$src/dots/quickshell" /etc/nixos/dots/quickshell
```

Giữ bản hiện tại trước khi chép lại file đã chọn. Ví dụ phục hồi một file
sau khi đã kiểm tra khác biệt và sao lưu phiên bản hiện tại

```sh
sudo install -o jj -g users -m 0644 "$src/dots/hypr/binds.lua" /etc/nixos/dots/hypr/binds.lua
```

Nếu repository đã mất, vẫn dùng được nixosctl của hệ thống đang chạy.
Khi /etc/nixos còn tồn tại, đổi tên nó sang đường dẫn dự phòng chưa tồn tại
trước khi phục hồi. Từ ngoài repository, kiểm tra đích rồi chạy

```sh
sudo test ! -e /etc/nixos && sudo cp -aT "$src" /etc/nixos
cd /etc/nixos
git fsck
git status
nixosctl check
nixosctl build
nixosctl diff
nixosctl test
```

Chỉ switch khi đã xác nhận hệ thống hoạt động. Dọn thư mục phục hồi riêng
sau khi đối chiếu xong vì nó chứa bản rõ của dữ liệu đã sao lưu.
