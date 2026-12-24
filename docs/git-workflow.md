# Quy trình Git từ Boxes đến laptop HP

> Flake hiện đã đăng ký HP với `ntgiang`. Bỏ qua bước khôi phục tài khoản và đăng ký lại host khi dùng cấu hình này.

Dùng một nhánh tích hợp lâu dài `main`. Mỗi tính năng có nhánh ngắn hạn.
Máy phát triển có thể thay đổi. Laptop HP chạy **commit đã kiểm chứng**, được
đánh dấu bằng tag. Không tự động kéo mọi thay đổi từ main về HP.

| Máy | Tài khoản | Cách dùng |
|---|---|---|
| j4n9-boxes | jj | Phát triển hiện tại, kiểm thử trước khi mở PR |
| j4n9-proxmox | jj | Có thể tiếp tục nhánh đang làm hoặc thử bản tích hợp |
| j4n9-hplaptop | ntgiang | Máy chính ổn định, chỉ nâng phiên bản có kiểm soát |

**Giữ nguyên HP trong giai đoạn chuyển tiếp.** Flake trên Boxes chưa xuất
`j4n9-hplaptop`. Commit `07311b0` chứa `users/ntgiang/` và cấu hình laptop
cũ. Chưa xác nhận đây là commit đang chạy trên HP. Giữ nhánh
`chore/project-hardening` đến khi xác minh trên máy thật. Đọc [mục 6](#hp)
trước khi đổi bất kỳ file nào trên HP.

- [1. Đọc trạng thái trên Boxes](#status)
- [2. Lưu công việc hiện tại trước khi đổi máy](#commit)
- [3. Chuyển máy khi công việc chưa xong](#move)
- [4. Hợp nhất các nhánh hiện tại bằng Pull Request](#merge)
- [5. Vòng phát triển thường ngày](#daily)
- [6. Giữ HP ổn định với ntgiang](#hp)
- [7. Xóa nhánh sau khi đã hợp nhất](#delete)
- [8. Xử lý sự cố thường gặp](#rescue)

<a id="status"></a>

## 1. Đọc trạng thái trên Boxes

Chạy từng khối trong terminal bằng tài khoản thường. Không dùng sudo cho Git.
Dừng nếu có lỗi hoặc kết quả khác dự kiến. Các ví dụ dùng SSH và trình duyệt,
không cần cài GitHub CLI.

```sh
cd /etc/nixos
hostname
git rev-parse --show-toplevel
git status -sb
git branch -avv
git remote -v
git config --get-all remote.origin.fetch
git ls-remote --symref origin HEAD 'refs/heads/*'
git diff --stat
git diff --cached --stat
git ls-files --others --exclude-standard
```

Trên Boxes cần thấy `j4n9-boxes`, `/etc/nixos`, nhánh `feat/gnome-boxes`
và origin là `git@github.com:Giangvp99/nixos-dotfiles.git`.
Nếu SSH báo lỗi, kiểm tra `ssh -T git@github.com` và tài khoản được nhận diện.
SSH GitHub có thể trả mã 1 dù xác thực thành công. Không đưa private key vào Git.

| Ký hiệu trong git status -sb | Ý nghĩa |
|---|---|
| `??` | File chưa được Git theo dõi |
| ` M`, ` D` | Thay đổi hoặc xóa chưa stage |
| ` A` | File mới đánh dấu bằng git add -N, chưa stage nội dung |
| `M `, `A ` | Đã stage, sẽ vào commit tiếp theo |
| `MM`, `AM` | Bản đã stage và bản trên đĩa khác nhau |

Cột đầu là index, cột sau là working tree. `git diff` xem phần chưa stage,
`git diff --cached` xem phần sắp commit. `git diff HEAD` xem tổng thay đổi
của file Git đã biết. File `??` cần mở riêng để đọc.

### Sửa chế độ chỉ theo dõi Proxmox một lần

Nếu dòng fetch chỉ có `feat/proxmox-vm`, mở rộng như sau. Fetch cập nhật
thông tin remote, không checkout file vào desktop.

```sh
git remote set-branches origin '*'
git fetch origin --prune --tags
git branch -r
git branch --set-upstream-to=origin/feat/gnome-boxes feat/gnome-boxes
git rev-list --left-right --count origin/feat/gnome-boxes...HEAD
git log --graph --oneline --decorate --all -20
```

Hai số lần lượt là commit riêng trên remote và local. Lúc rà soát, cả hai
đầu Boxes ở `d245b0a`. Nếu số đầu khác 0, giữ bản local bằng commit và xử lý
theo mục 8 trước khi push. Không force push.

<a id="commit"></a>

## 2. Lưu công việc hiện tại trước khi đổi máy

### 2.1. Tạo điểm khôi phục

Nếu đã kích hoạt công cụ trên Boxes, chạy theo [hướng dẫn backup](backup.md).
Khởi tạo kho nếu đây là lần đầu. Ghi lại ID snapshot và kiểm tra restore.

```sh
nixosctl backup
nixosctl backup-list
nixosctl backup-check
nixosctl backup-restore latest
```

Nếu chưa có công cụ, lưu bản sao riêng ngoài checkout trên ổ an toàn.
Ví dụ sau tạo thư mục riêng trong home, gồm cả .git, index và file chưa commit.
Thay HOME bằng điểm lưu trữ an toàn nếu cần chống mất máy. Bản tar chưa mã hóa.

```sh
save=$(mktemp -d "$HOME/nixos-before-merge.XXXXXXXX")
printf '%s\n' "$save"
tar -C /etc/nixos --exclude=./result --exclude=./.aws --exclude=./.codex --exclude=./.agents -czf "$save/checkout.tar.gz" .
tar -tzf "$save/checkout.tar.gz" | grep -E '^\./(\.git/HEAD|flake.nix|users/jj/home.nix)$'
```

Tag, branch và bundle Git chỉ lưu lịch sử commit. Chúng không đủ để giữ
các thay đổi chưa commit. Không sao chép các khóa qua Git.

### 2.2. Stage đúng nội dung

Tại lần kiểm tra, hai file Codex và home có bản stage cũ. Xem chúng trước
khi chọn đưa bản cuối trên đĩa vào commit. Đảm bảo muốn dùng bản cuối.

```sh
git diff --cached -- modules/home/programs/codex.nix users/jj/home.nix
git diff -- modules/home/programs/codex.nix users/jj/home.nix
git diff HEAD -- flake.lock hosts/j4n9-boxes/hardware.nix
git status --short
```

Rà soát riêng UUID của Boxes, dependency trong lock, tài liệu và số liệu
benchmark. Không stage khóa age/SSH, token, nội dung giải mã, result, kho
backup hoặc log chứa dữ liệu cá nhân. Các thay đổi của sáu nhiệm vụ phụ thuộc
lẫn nhau, ví dụ checks gọi Lua test mới. Với đợt chuyển tiếp này, tạo **một
commit tích hợp đã kiểm thử** nếu đã duyệt toàn bộ danh sách sau.

```sh
git add -- .github/workflows/checks.yml AGENTS.md docs flake.nix flake.lock
git add -- hosts/j4n9-boxes lib modules/home modules/nixos profiles users/jj/home.nix
git add -- dots/hypr dots/quickshell themes/background-test.sh
git status --short
git diff --cached --stat
git diff --cached --check
git diff --cached
git diff --exit-code
git ls-files --others --exclude-standard
```

Các lệnh theo thư mục bao gồm **file mới và file đã xóa**. Nhấn q để thoát
trình xem diff. Nếu chọn nhầm, dùng `git restore --staged -- tên-file` để bỏ
stage mà giữ nội dung trên đĩa. Dùng `git add -p -- tên-file` để chọn từng
đoạn (y nhận, n bỏ, s tách, q dừng). Xem lại diff sau khi chỉnh.
Hai lệnh cuối cần không in thay đổi ngoài dự kiến. Nix đọc file trên đĩa
mà Git biết, nên nếu còn sửa sau khi stage, bản test có thể khác bản commit.

### 2.3. Kiểm tra, commit và push

```sh
nix flake check --no-write-lock-file --keep-going --print-build-logs
nix build --no-link .#nixosConfigurations.j4n9-boxes.config.system.build.toplevel
git config user.name
git config user.email
git status -sb
```

Khi mọi thứ đúng, tạo commit local. Nếu thiếu thông tin tác giả, đặt
`git config --local user.name` và `git config --local user.email` kèm giá trị
của bạn. Tên tài khoản Linux và tác giả commit có thể khác nhau.

```sh
git commit -m "feat(nixos): integrate VM configuration, recovery, checks and desktop improvements"
git show --stat --oneline HEAD
git status --short
git push --dry-run origin HEAD:refs/heads/feat/gnome-boxes
git push -u origin feat/gnome-boxes
git fetch origin
git rev-list --left-right --count origin/feat/gnome-boxes...HEAD
git rev-parse HEAD
```

Kỳ vọng working tree sạch và kết quả `0 0`. Lưu SHA đầy đủ để đối chiếu
trên máy tiếp theo. Commit chỉ lưu local. Push đưa commit lên GitHub.
Push một nhánh tính năng chưa cập nhật main và chưa triển khai máy nào.

<a id="move"></a>

## 3. Chuyển máy khi công việc chưa xong

Không cần merge chỉ vì sắp rời Boxes. Commit phần đang làm trên nhánh riêng,
có thể dùng tiêu đề `wip(desktop): checkpoint before moving machines`.
Đừng đưa WIP vào main. Push và kiểm tra `0 0` như trên.
Stash, file chưa theo dõi, file bị ignore và key cá nhân không đi theo push.

Trên máy mới, nếu /etc/nixos đã có Git thì **không clone đè**. Để tránh
đổi giao diện đang chạy, dùng checkout riêng trong home ngay cả khi máy mới
là HP. Ví dụ tên thư mục bên dưới phải chưa tồn tại.

```sh
mkdir -p "$HOME/src"
git clone --branch feat/gnome-boxes git@github.com:Giangvp99/nixos-dotfiles.git "$HOME/src/nixos-dev"
cd "$HOME/src/nixos-dev"
git branch -vv
git status -sb
git rev-parse HEAD
git rev-list --left-right --count '@{upstream}...HEAD'
nix flake check --no-write-lock-file --keep-going
```

So sánh SHA với máy cũ. Nếu nhánh đã merge và đã xóa, clone `--branch main`
và tạo nhánh mới theo mục 5. Với checkout phát triển đã tồn tại, fetch,
kiểm tra sạch rồi dùng `git switch feat/gnome-boxes` và `git pull --ff-only`.
Nếu chưa có nhánh local dùng `git switch --track origin/feat/gnome-boxes`.

Trong checkout phụ, chạy lệnh Nix trực tiếp với `.`. `nixosctl` dùng đường dẫn
của hệ thống đang chạy, thường là /etc/nixos. Đừng chạy switch trên HP để thử
cấu hình VM. Nếu máy mới có phần cứng khác, xem [thêm host](adding-host.md).

<a id="merge"></a>

## 4. Hợp nhất các nhánh hiện tại bằng Pull Request

Cập nhật và kiểm tra lại lịch sử ngay trước khi mở PR.

```sh
git fetch origin --prune
git branch -r --merged origin/feat/gnome-boxes
git log --oneline origin/feat/gnome-boxes..origin/main
git diff --stat origin/main...origin/feat/gnome-boxes
git diff --stat origin/feat/gnome-boxes...origin/main
```

Khi rà soát, Proxmox và hardening đều là tổ tiên của Boxes. Main có các
merge commit riêng nhưng diff phía main từ điểm chung trống. Nếu vẫn đúng,
chỉ cần **một PR từ feat/gnome-boxes vào main**. Nếu một nhánh có commit
mới chưa nằm trong Boxes, giữ nhánh đó và review phần riêng trước.

1. Mở [PR mới trên GitHub](https://github.com/Giangvp99/nixos-dotfiles/compare/main...feat/gnome-boxes).
2. Kiểm tra base là `main`, compare là `feat/gnome-boxes`. Đọc Files changed,
   nhất là host, secrets, lock và workflow. Ghi rõ HP chưa được hỗ trợ bởi bản này.
3. Tạo PR. Chờ Nix checks thành công, kiểm tra log và kết quả test desktop.
   Nếu chưa thấy check, xem Actions và quyền chạy workflow trước khi merge.
4. Chọn **Create a merge commit** để bảo toàn SHA lịch sử và hỗ trợ kiểm tra
   tổ tiên khi xóa nhánh. Nếu chỉ cho squash/rebase, giữ nhánh cũ để rà soát
   thủ công. Không dùng xóa cưỡng bức khi kiểm tra tổ tiên thất bại.
5. Sau khi xác nhận merge, đợi CI trên main qua. Chưa bấm Delete branch.

Trên Boxes, chỉ đổi nhánh khi working tree sạch. Việc đổi file trong dots
có thể reload giao diện ngay. Dùng checkout phụ nếu đang làm việc quan trọng.

```sh
git fetch origin --prune
git branch --list main
# Nếu chưa có main local
git switch --track origin/main
# Nếu đã có main local, dùng git switch main thay cho lệnh ngay trên
git pull --ff-only
git status -sb
git branch -r --merged origin/main
git merge-base --is-ancestor feat/gnome-boxes origin/main && echo "Boxes đã vào main"
```

Nếu không thấy xác nhận, dừng dọn nhánh. Không cần merge lại PR ở local.

<a id="daily"></a>

## 5. Vòng phát triển thường ngày

Bắt đầu trong checkout phát triển sạch. Ví dụ thêm tính năng lịch.

```sh
git switch main
git pull --ff-only
git switch -c feat/calendar
# Sau khi sửa file, xem diff và chọn từng đoạn
git diff
git add -p -- dots/quickshell
git diff --cached --check
git diff --cached
nix flake check --no-write-lock-file --keep-going
git commit -m "feat(calendar): improve month navigation"
git push -u origin feat/calendar
```

Với file mới, dùng `git add -- đường-dẫn` trước khi kiểm tra. Các lần sau
trên cùng nhánh chỉ cần commit và `git push`. Mở PR về main như mục 4.
Dùng `fix/...` cho sửa lỗi, `research/...` cho thử nghiệm. Không cần một
nhánh lâu dài cho mỗi thiết bị. Chỉ đưa thử nghiệm đã chọn qua PR.

<a id="hp"></a>

## 6. Giữ HP ổn định với ntgiang

### 6.1. Ghi nhận bản thật trên HP trước khi nâng cấp

Chạy ngay trên HP, giữ nguyên nhánh và user. Không chạy pull hay switch lúc này.

```sh
cd /etc/nixos
hostname
id -un
git remote -v
git status -sb
git rev-parse HEAD
git log -1 --oneline
readlink -f /run/current-system
git ls-files hosts/j4n9-hplaptop users/ntgiang
```

Kỳ vọng hostname `j4n9-hplaptop`, tài khoản `ntgiang`. Git HEAD có thể
khác cấu hình đang boot. Ghi lại cả hai. Sao lưu checkout, dữ liệu cá nhân
và khóa SOPS riêng. Nếu còn thay đổi local, giữ chúng trên nhánh bảo tồn,
review, commit và push trước khi đổi nhánh. Chỉ gắn tag sau khi xác nhận
commit sạch tái tạo được bản HP đang dùng.

```sh
tag="stable/hp-$(date +%F)-$(git rev-parse --short HEAD)"
git tag -a "$tag" -m "Verified HP configuration for ntgiang"
git push origin "refs/tags/$tag"
git ls-remote --tags origin "refs/tags/$tag*"
```

Nếu tag đã tồn tại, kiểm tra SHA và không ghi đè. Ghi lại tên tag cũ để rollback.
Không gắn nhãn stable cho `07311b0` chỉ vì đó là mốc cũ trong GitHub.

### 6.2. Đưa HP trở lại flake qua PR riêng

Làm trong checkout phát triển từ main mới nhất. Những bước này dành cho lần
tích hợp laptop sau này, không cần để tiếp tục làm việc trên Boxes.

```sh
git switch main
git pull --ff-only
git fetch origin --tags
git switch -c feat/restore-hp-ntgiang
git tag --list 'stable/hp-*'
git ls-tree -r --name-only 07311b0 -- users/ntgiang hosts/j4n9-hplaptop
```

Chọn tag HP đã xác nhận, đặt biến `hp_tag` bằng đúng tên tag. So sánh
`git diff "$hp_tag" HEAD -- hosts/j4n9-hplaptop profiles users/ntgiang`.
Chỉ khi thư mục user chưa tồn tại và tag có đủ hai file, dùng
`git restore --source="$hp_tag" -- users/ntgiang`. Giữ nguyên UID, home
`/home/ntgiang`, stateVersion, nhóm, Plasma, Hyprland và hardware thực tế.
Không chép đè toàn bộ flake cũ lên main.

- Trong flake thêm `j4n9-hplaptop.users = [ ./users/ntgiang ];` vào hosts,
  bỏ tên HP khỏi referenceHosts. Không gán jj cho laptop.
- Profile chung hiện đặt `checkUser` và Nix trustedUsers theo jj. Chuyển giá trị
  riêng về từng host, bảo toàn chính sách HP đã kiểm chứng. So sánh cả Docker,
  SOPS, power, touchpad, boot, UUID và dịch vụ với bản cũ.
- Kiểm tra thay đổi của module dùng chung. Khôi phục hai file user chưa đủ
  đảm bảo desktop HP giống trước. Duy trì bản ổn định đến khi kiểm thử xong.

```sh
git add -- users/ntgiang flake.nix
# Stage thêm chính xác các file host và profile đã sửa
git diff --cached
nix flake check --no-write-lock-file --keep-going
hp=.#nixosConfigurations.j4n9-hplaptop.config
nix eval --raw "$hp.home-manager.users.ntgiang.home.homeDirectory"
nix eval --json "$hp.users.users.ntgiang.isNormalUser"
nix eval --raw "$hp.systemd.services.nixos-update-check.serviceConfig.User"
nix build --no-link "$hp.system.build.toplevel"
```

Kỳ vọng lần lượt là `/home/ntgiang`, `true`, `ntgiang` nếu timer được bật.
Duyệt PR và build lại commit kết quả trên main. Không triển khai tự động.

### 6.3. Thử bản mới mà vẫn giữ checkout HP cũ

Trên HP, giữ /etc/nixos tại bản ổn định. Trong clone riêng thuộc ntgiang,
checkout SHA ứng viên đã review. Đây là bước có thay đổi hệ thống tạm thời.
Chuẩn bị TTY và bản sao dữ liệu trước. Ví dụ sau dùng đường dẫn checkout
riêng cho cả liên kết dots để tránh trộn desktop cũ và mới.

```sh
git fetch origin
git switch --detach origin/main
git rev-parse HEAD
git status --short
```

Xác nhận SHA đúng bản đã duyệt. Để thử cả dots trong checkout riêng, tạo
một nhánh thử local từ SHA này, đặt `my.paths.repository` ở host HP thành
đường dẫn tuyệt đối của clone riêng. Kiểm tra lại diff. Không commit override
cục bộ vào main. Chỉ thực hiện khi flake đã hỗ trợ HP và đang ở đúng máy.

```sh
nix flake check --no-write-lock-file
candidate=$(nix build --no-link --print-out-paths .#nixosConfigurations.j4n9-hplaptop.config.system.build.toplevel)
nvd diff /run/current-system "$candidate"
sudo nixos-rebuild test --flake .#j4n9-hplaptop
```

Kiểm tra đăng nhập ntgiang, mạng, màn hình, bàn phím, touchpad, bộ gõ,
âm thanh, suspend và Home Manager. Test có thể ảnh hưởng phiên hiện tại.
Nếu lỗi, khởi động lại generation mặc định trước đó và kiểm tra lại Home
Manager. Xem [khôi phục](recovery.md). Không xóa checkout thử khi còn dùng.

Để triển khai chính thức, trở về /etc/nixos sạch đã sao lưu. Chọn đúng SHA
đã review, không chứa override đường dẫn. Ví dụ đặt biến `candidate_sha`
bằng SHA đầy đủ đã ghi ở trên. Thực hiện trong cửa sổ bảo trì từ TTY.

```sh
cd /etc/nixos
git fetch origin --tags refs/heads/main:refs/remotes/origin/main
git status --short
git show --no-patch --oneline "${candidate_sha:?Chưa đặt SHA ứng viên}"
git merge-base --is-ancestor "$candidate_sha" origin/main && git switch --detach "$candidate_sha"
nix flake check --no-write-lock-file
sudo nixos-rebuild test --flake .#j4n9-hplaptop
```

Sau khi kiểm tra thành công với đường dẫn thật, mới chạy
`sudo nixos-rebuild switch --flake .#j4n9-hplaptop`. Khởi động lại và kiểm
tra lần cuối rồi gắn tag stable theo mục 6.1. Laptop có thể ở detached HEAD
tại commit đã duyệt. Không phát triển hoặc pull trong checkout triển khai.
Để quay lại, dùng `git switch --detach "$hp_tag"` tại checkout sạch rồi
khôi phục generation tương ứng. Rollback NixOS không tự khôi phục dots.

<a id="delete"></a>

## 7. Xóa nhánh sau khi đã hợp nhất

Chỉ dọn khi máy liên quan đã chuyển sang quy trình mới, không còn việc chưa
push trên bất kỳ máy nào và PR đã merge. Hỏi lại trên từng máy bằng
`git status -sb`, `git branch -vv` và `git log --oneline '@{upstream}..HEAD'`
nếu có upstream. GitHub không thấy commit chỉ nằm trên máy khác.

Ví dụ dọn Boxes từ checkout phát triển, sau khi đã chuyển sang main sạch.

```sh
git switch main
git fetch origin --prune
git pull --ff-only
git worktree list
branch=feat/gnome-boxes
git log --oneline "origin/main..origin/$branch"
git log --oneline "origin/main..$branch"
git branch -r --merged origin/main
```

Hai log phải trống và không được có lỗi. Lưu mốc remote trước khi xóa.

```sh
tip=$(git rev-parse --verify "origin/$branch^{commit}")
archive="archive/$branch-$(git rev-parse --short "$tip")"
git merge-base --is-ancestor "$tip" origin/main &&
  git tag -a "$archive" "$tip" -m "Archive $branch" &&
  git push origin "refs/tags/$archive"
git ls-remote --tags origin "refs/tags/$archive*"
```

Kiểm tra tag đã push đúng commit. Chỉ khi đã quyết định xóa, chạy riêng
từng lệnh. Lease bảo vệ nếu người khác vừa push commit mới.

```sh
git merge-base --is-ancestor "$branch" origin/main && git branch -d "$branch"
git merge-base --is-ancestor "$tip" origin/main &&
  git push --force-with-lease="refs/heads/$branch:$tip" origin ":refs/heads/$branch"
git fetch origin --prune
git branch -avv
```

`git branch -d` xóa local. Dòng push với nguồn rỗng xóa đúng ref trên GitHub
nếu SHA chưa đổi. Không thay bằng `-D` hoặc `--force`. Nếu chỉ có nhánh remote,
bỏ kiểm tra và lệnh dành cho local. Nếu remote đã bị xóa, chỉ kiểm tra
nhánh local so với origin/main rồi dọn local. Lặp lại từ đầu cho
`feat/proxmox-vm` khi máy đó đã chuyển xong. Giữ `chore/project-hardening`
đến khi HP có tag xác nhận, nhánh bảo tồn nếu cần và bản mới chạy ổn định.
Không xóa main. Các clone khác cần fetch --prune và tự dọn local.

<a id="rescue"></a>

## 8. Xử lý sự cố thường gặp

- **Push bị từ chối**. Fetch, xem `git log --left-right --oneline HEAD...'@{upstream}'`.
  Trên nhánh tính năng sạch, dùng `git merge '@{upstream}'` nếu cần giữ cả hai phía.
- **Nhánh tính năng chậm hơn main**. Đứng trên nhánh tính năng sạch và chạy
  `git fetch origin`, rồi `git merge origin/main`. Lệnh này đưa main vào nhánh
  đang làm. PR ở mục 4 đưa thay đổi theo chiều ngược lại.
- **Conflict**. Dùng `git status`, mở từng file, chọn nội dung cần giữ, bỏ
  các dấu phân cách conflict, `git add -- tên-file`, kiểm tra diff và test,
  rồi `git merge --continue` và push. Nếu muốn hủy lần merge bắt đầu từ
  checkout sạch, dùng `git merge --abort`. Không chọn hàng loạt một phía
  cho hardware, tài khoản hoặc flake.lock.
- **Commit sai đã push**. Tạo nhánh sửa từ main và dùng `git revert SHA`
  cho commit thường. Với merge commit, kiểm tra parent rồi mới dùng
  `git revert -m 1 SHA` nếu parent 1 đúng là main trước merge. Test và mở PR.
- **Cần lấy lại nhánh đã xóa**. Fetch tags, dùng
  `git switch -c rescue/boxes "$archive"` với đúng tên tag đã lưu.
  Nếu chưa có tag, tìm SHA bằng `git reflog --all` trên máy từng làm việc
  rồi tạo nhánh cứu hộ từ SHA. Reflog có thể hết hạn.
