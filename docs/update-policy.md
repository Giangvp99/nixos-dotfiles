# Chính sách cập nhật

## Mục tiêu

Cập nhật phải được kiểm tra trước khi áp dụng, không tự động `switch`, không trộn dependency update với refactor lớn và luôn có đường quay lại.

## Tần suất

Khuyến nghị một đến hai tuần một lần.

## Điều kiện trước cập nhật

- Git sạch.
- Cấu hình hiện tại đã commit.
- Không đang thực hiện refactor lớn.
- Có thời gian kiểm tra.
- Có thể khởi động lại máy nếu cần.

```bash
cd /etc/nixos
git status
```

## Quy trình thông thường

```bash
nixosctl update
```

Lệnh kiểm tra các file Git đang theo dõi, cập nhật flake.lock và chạy nix flake check.
Nếu cập nhật hoặc kiểm tra thất bại, lệnh khôi phục lock file trước đó.

Chạy `nixosctl diff` để build cấu hình hiện tại và so sánh với hệ thống đang chạy.
Lệnh dùng đường dẫn do Nix trả về, giữ nguyên symlink `result` và không kích hoạt hệ thống.

Sau đó:

```bash
nixosctl test
systemctl --failed
systemctl --user --failed
journalctl -p 3 -b --no-pager
```

Nếu ổn:

```bash
nixosctl switch
git add flake.lock
git commit -m "chore: update flake inputs"
```

## Khi cập nhật lỗi

```bash
git restore flake.lock
nixosctl check
nixosctl build
```

Không switch khi check hoặc build chưa thành công.

## Nâng phiên bản NixOS

```bash
git switch -c upgrade/nixos-<version>
```

Cập nhật đồng bộ nixpkgs, Home Manager, Stylix và các input theo release.

Không đồng thời nâng NixOS, đổi desktop, đổi kernel, thay filesystem và tái cấu trúc lớn.

## Stable và unstable

Stable là mặc định. Unstable chỉ dùng cho package cụ thể và phải nhìn thấy rõ ở module sử dụng.

## State version

Không tự động thay đổi:

```nix
system.stateVersion
home.stateVersion
```

## Checklist

```text
[ ] Git sạch
[ ] Có commit ổn định
[ ] Update thành công
[ ] Đã xem diff
[ ] Test thành công
[ ] Không có unit lỗi
[ ] Switch thành công
[ ] flake.lock đã commit
```

## Kiểm tra định kỳ

Timer nixos-update-check chạy bằng tài khoản sở hữu repository (jj).
Khi có thay đổi đã stage hoặc chưa stage ở file được Git theo dõi, tác vụ
ghi log bỏ qua. Lỗi đọc Git, cập nhật hoặc build khiến service thất bại.
Tác vụ chỉ giải nén HEAD vào thư mục tạm, cập nhật và build tại đó.
File chưa được Git theo dõi không tham gia kiểm tra.

```sh
systemctl status nixos-update-check.timer
journalctl -u nixos-update-check.service -n 40 --no-pager
```
