# Thêm host mới

## 1. Tạo thư mục

```bash
cd /etc/nixos
mkdir -p hosts/my-host
```

Cấu trúc tối thiểu:

```text
hosts/my-host/
├── default.nix
├── home.nix
└── hardware.nix
```

## 2. Sinh hardware configuration

Thực hiện trên chính máy mới:

```bash
sudo nixos-generate-config --show-hardware-config   > /etc/nixos/hosts/my-host/hardware.nix
```

Không sao chép `hardware.nix` từ máy khác.

## 3. Tạo host

```nix
{
  imports = [
    ./hardware.nix
    ../../profiles/nixos/base.nix
  ];

  home-manager.users.jj.imports = [ ./home.nix ];
  networking.hostName = "my-host";
  system.stateVersion = "<state-version-ban-đầu>";
}
```

Laptop Plasma:

```nix
{
  imports = [
    ./hardware.nix
    ../../profiles/nixos/base.nix
    ../../profiles/nixos/desktop.nix
    ../../profiles/nixos/laptop.nix
    ../../profiles/nixos/plasma.nix
  ];

  home-manager.users.jj.imports = [ ./home.nix ];
  networking.hostName = "my-host";
  system.stateVersion = "26.05";
}
```

Tạo `hosts/my-host/home.nix` theo mẫu Boxes. Chọn các profile Home Manager tại đây, chẳng hạn `base.nix`, `development.nix` và `vietnamese-input.nix`.

## 4. Khai báo trong flake

```nix
hosts = {
  my-host = {
    system = "x86_64-linux";
    users = [
      ./users/jj
    ];
  };
};
```

Thêm mục vào `hosts` trong flake.nix. Tên mục, thư mục và `networking.hostName` phải trùng nhau. Máy chỉ để tham khảo thuộc `referenceHosts`. Mỗi thư mục chỉ thuộc một danh sách.

## 5. Kiểm tra

```bash
git add hosts/my-host
nix flake check --no-write-lock-file
nix eval --json .#nixosConfigurations --apply builtins.attrNames

nix eval   .#nixosConfigurations.my-host.config.networking.hostName

nix build   .#nixosConfigurations.my-host.config.system.build.toplevel
```

Trên máy đích:

```bash
sudo nixos-rebuild test --flake /etc/nixos#my-host
systemctl --failed
systemctl --user --failed
journalctl -p 3 -b --no-pager
```

Sau khi ổn:

```bash
sudo nixos-rebuild switch --flake /etc/nixos#my-host
```

## Checklist

```text
[ ] Có hardware.nix của đúng máy
[ ] Host chỉ import profile cần thiết
[ ] Không chứa cấu hình ứng dụng người dùng
[ ] Có system.stateVersion
[ ] Được khai báo tường minh trong flake
[ ] Có trong nixosConfigurations và qua kiểm tra host-registry
[ ] Build và test thành công
```
