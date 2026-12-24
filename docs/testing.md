# Kiểm thử tự động

Từ gốc repository, chạy `nixosctl check` hoặc dùng cùng lệnh với GitHub Actions

```sh
nix flake check --no-write-lock-file --keep-going --print-build-logs
```

Nix đánh giá cấu hình các máy đang dùng và chạy các kiểm tra sau.
Lệnh này không build toàn bộ hệ điều hành hoặc kích hoạt cấu hình.

| Check | Phạm vi |
|---|---|
| formatting | treefmt, nixpkgs-fmt, deadnix, statix |
| host-registry | Đối chiếu thư mục máy với hai danh sách trong flake |
| profile-matrix | Kiểm tra bộ gõ, ứng dụng, desktop và dịch vụ theo từng máy |
| lua-syntax | luac 5.4 kiểm tra từng file Lua |
| hyprland-unit-tests | Mode Manager với API Hyprland giả lập |
| qml-syntax | Qt 6 qmlformat đọc từng file QML, không ghi lại |
| python-syntax | Biên dịch trong bộ nhớ, không chạy script |
| shellcheck | Phân tích file .sh, không gọi curl |

## Chạy riêng và đọc lỗi

```sh
nix build --no-link -L .#checks.x86_64-linux.hyprland-unit-tests
```

Thay tên cuối bằng check cần chạy. Dùng `nix log` với đường dẫn .drv trong
thông báo lỗi để đọc lại log. Đưa file mới vào Git bằng `git add -N <file>`
để Nix thấy chúng. Thêm tình huống hồi quy Mode Manager vào
`dots/hypr/tests/modes.lua` rồi chạy lại check tương ứng.

## Phiên desktop

Kiểm tra QML chỉ xác nhận cú pháp. Import, tương tác và hành vi hiển thị cần
kiểm thử riêng. Đọc [hướng dẫn Hyprland](../dots/hypr/tests/README.md) và
điều kiện đầu mỗi script trong `dots/quickshell/tests/` trước khi chạy trên
Proxmox. Một số bài thay đổi focus hoặc tạo màn hình ảo.

GitHub Actions chạy khi có PR, push lên nhánh mặc định hoặc yêu cầu thủ công.
Bản chạy mới thay thế bản đang chạy của cùng PR. Giới hạn mỗi job là 30 phút.
