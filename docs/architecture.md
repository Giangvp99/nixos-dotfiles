# Kiến trúc dự án NixOS

## Mục tiêu

Dự án phải rõ ràng, ổn định, dễ kiểm tra, dễ mở rộng nhiều host và nhiều người dùng; không phụ thuộc import ngầm và không tạo abstraction khi chưa có nhu cầu thực tế.

## Nguyên tắc xuyên suốt

```text
Module  → cung cấp một khả năng
Profile → lựa chọn và phối hợp nhiều khả năng
Host    → mô tả máy, phần cứng và ngoại lệ
User    → tạo tài khoản và nối Home Manager
Home    → mô tả môi trường cá nhân
Lib     → ghép các lớp thành hệ thống
Flake   → khai báo đầu vào và danh sách hệ thống
```

## Luồng ghép cấu hình

```text
flake.nix
└── lib/mk-host.nix
    └── hosts/<hostname>/default.nix
        ├── hardware.nix
        ├── profiles/nixos/*
        │   └── modules/nixos/*
        ├── home.nix → profiles/home/* → modules/home/*
        └── users/<username>/default.nix → users/<username>/home.nix
```

## Module

Module cung cấp một capability độc lập, định nghĩa option trong namespace `my.*`, cấu hình package hoặc service thuộc capability đó và được bật bằng `lib.mkIf`.

Module không được import profile hoặc host, không chứa hostname hay user cụ thể, không tự quét thư mục và không quyết định vai trò tổng thể của máy.

## Profile

Profile import và phối hợp các module cùng lớp. Profile có thể bật capability và chọn mặc định theo vai trò, nhưng không chứa UUID, hostname, tên user hoặc cấu hình ứng dụng dài.

Chỉ tạo profile khi có vai trò thực tế hoặc một tổ hợp được dùng lặp lại.

## Host

`hosts/<hostname>/home.nix` chọn các profile Home Manager qua `home-manager.users.jj.imports`.

Host chứa `hardware.nix`, hostname, profile được chọn, ngoại lệ riêng của máy và `system.stateVersion`.

Host không chứa cấu hình chi tiết Git, VS Code, trình duyệt, shell hoặc danh sách package người dùng lớn.

## User và Home

`users/<username>/default.nix` tạo tài khoản NixOS, gán nhóm, chọn shell và nối Home Manager.

`users/<username>/home.nix` khai báo thông tin cá nhân và giữ `home.stateVersion`.

## Ranh giới NixOS và Home Manager

NixOS sở hữu boot, kernel, hardware, networking, system service, firewall, daemon ảo hóa, display manager, desktop environment nền, user account, system secret và font hệ thống.

Home Manager sở hữu ứng dụng người dùng, terminal, shell, Git, trình duyệt, editor, XDG, MIME, Plasma user settings và user service.

## Chiều phụ thuộc hợp lệ

```text
flake → lib → host → NixOS profile → NixOS module
host → home.nix → Home profile → Home module
```

## Chiều phụ thuộc bị cấm

```text
module → profile
module → host
profile → host
NixOS module → Home module
Home module → NixOS module
module dùng chung → user cụ thể
```

## Namespace

NixOS:

```text
my.core.*
my.hardware.*
my.desktop.*
my.services.*
my.security.*
my.virtualization.*
```

Home Manager:

```text
my.core.*
my.desktop.*
my.programs.*
my.services.*
my.shell.*
```

Không dùng lại `systemSettings.*` hoặc `userSettings.*`.

## Quy tắc import

Host và module phải được khai báo tường minh. Không dùng `builtins.readDir` để tự sinh danh sách host hoặc module. `builtins.readDir` chỉ được dùng cho dữ liệu như danh sách theme.

## Quy tắc mở rộng

- Chỉ tạo module khi có capability độc lập.
- Chỉ tạo profile khi có vai trò thực tế.
- Chỉ tạo helper trong `lib/` khi có ít nhất hai trường hợp lặp.
- Stable là mặc định; unstable là ngoại lệ nhìn thấy rõ.
- Không dùng `mkForce` để che xung đột chưa hiểu.
- `system.stateVersion` chỉ đặt trong host.
- `home.stateVersion` chỉ đặt trong user home.

## Đường dẫn và ứng dụng Hyprland

Đổi vị trí checkout bằng cách đặt `my.paths.repository = "/srv/nixos";`
trong cấu hình host. Dùng đường dẫn tuyệt đối, không thêm dấu / cuối.
Đảm bảo checkout đã có ở vị trí mới trước khi kích hoạt. Nix suy ra
`my.paths.dots` và chuyển cả hai đường dẫn tới Home Manager qua `repoPaths`.
Kiểm tra lại các override riêng của `flakeDirectory` nếu có.
Trên Boxes, backup và các mẫu loại trừ cũng chuyển theo đường dẫn mới.

Đặt lệnh mở ứng dụng trong profile Home Manager hoặc cấu hình người dùng.
Ví dụ sau giả định các lệnh đã được cài đặt.

```nix
my.desktop.hyprland = {
  terminal = "alacritty";
  fileManager = "dolphin";
  browser = "brave";
};
```

Fuzzel dùng cùng terminal. Cửa sổ terminal nổi vẫn dùng tùy chọn riêng của
Kitty. Trình duyệt mặc định của hệ thống do module Brave quản lý.

Sau khi kích hoạt thay đổi Nix, đăng nhập lại để Hyprland nhận
`HYPR_CONFIG_DIR`, `HYPR_TERMINAL`, `HYPR_FILE_MANAGER` và `HYPR_BROWSER`.
Phiên cũ dùng giá trị dự phòng nếu thiếu biến. File Lua và QML vẫn liên kết
trực tiếp tới dots, nên có thể sửa và reload mà không cần build lại.
