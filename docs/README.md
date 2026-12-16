# Tài liệu dự án

- [Quy trình Git từ Boxes đến laptop HP](git-workflow.md)
- [Kiến trúc dự án](architecture.md)
- [Thêm module mới](adding-module.md)
- [Kiểm thử tự động](testing.md)
- [Thêm host mới](adding-host.md)
- [Thêm người dùng](adding-user.md)
- [Chính sách cập nhật](update-policy.md)
- [Khôi phục hệ thống](recovery.md)
- [Sao lưu và phục hồi trên Boxes](backup.md)

## Danh sách máy

| Máy | Trạng thái | Tài khoản |
|---|---|---|
| j4n9-boxes | Máy ảo GNOME Boxes | jj |
| j4n9-proxmox | Máy ảo Proxmox | jj |
| j4n9-hplaptop | Máy ổn định, giữ cấu hình cũ đến khi tích hợp lại | ntgiang |

Xem danh sách máy có thể build bằng `nix eval --json .#nixosConfigurations --apply builtins.attrNames`.
Flake hiện chưa build HP. Giữ checkout ổn định trên laptop và làm theo [quy trình chuyển đổi HP](git-workflow.md#hp).
