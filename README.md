# NixOS Configuration

面向 AMD x86-64 工作站与 Lenovo IdeaPad Pro 5 14APH8 笔记本的个人 NixOS 和 Home Manager 配置。

[English](README.en.md)

---

## 中文

### 项目概览

这是一套面向个人设备的完整系统配置，而不是可直接套用到任意机器的通用模块库。它同时管理 NixOS、Home Manager、启动链、磁盘挂载、桌面会话、开发工具和常用应用。

| 项目 | 当前值 |
|---|---|
| 架构 | <code>x86_64-linux</code> |
| Flake 输出 | <code>nixosConfigurations.desktop</code>、<code>nixosConfigurations.laptop</code> |
| 主机名 | <code>nixos</code>（两台主机保持一致） |
| 用户名 | <code>ben</code> |
| Nixpkgs | <code>nixos-unstable</code> |
| NixOS / Home Manager state version | <code>25.11</code> |
| 时区 | <code>Asia/Taipei</code> |
| 桌面会话 | Hyprland、niri、Mango 与 Umbriel |
| 登录管理器 | greetd + Noctalia Greeter |
| 系统盘 | Btrfs，启用 zstd 压缩与 Snapper |
| 启动链 | Limine（Secure Boot） |

主要能力：

- 使用 Flake 统一组合 NixOS、Home Manager、Limine、sops-nix 与 Noctalia。
- 同时提供 Hyprland 动态平铺、niri 滚动平铺、Mango 多布局标签式会话和 Umbriel 多布局合成器会话。
- 由 Noctalia 提供状态栏、启动器、剪贴板、通知、壁纸和会话界面。
- 使用 Fcitx5 + Rime Ice，提供中英文输入。
- 使用 PipeWire、NetworkManager、BlueZ/Blueman、UDisks2 与桌面门户。
- 使用 Btrfs 子卷和周期 TRIM；保留 Snapper，由用户手动管理快照和清理。
- ChatGPT、DeepSeek Harness 和 OBS Bilibili 插件使用 nixpkgs；AudioMonitor 与弹幕 TUI 使用上游 flake，并集成 [linuxqq-wayland-fix](https://github.com/SHORiN-KiWATA/linuxqq-wayland-fix) 修复 QQ 的 Wayland 剪贴板、屏幕共享与截图。
- 由 Noctalia 模板统一桌面、GTK3/GTK4、Kitty 与 Qt/KDE 配色，保留 Papirus Dark 图标与 Bibata 光标。

### 多主机模型

仓库在 <code>master</code> 分支上同时维护台式机与笔记本两套 Flake 输出（原有 <code>laptop</code> 分支已合并进来，仅保留作历史参考）。两台主机共用同一份 <code>flake.lock</code>、<code>modules/</code> 与大部分 <code>home/</code> 配置；系统主机名（<code>networking.hostName</code>）均保持为 <code>nixos</code>，仅通过 Flake 输出名 <code>desktop</code> 和 <code>laptop</code> 区分构建目标。

| 范围 | <code>desktop</code>（台式机） | <code>laptop</code>（笔记本） |
|---|---|---|
| 用途 | 带 Disko 的 AMD x86-64 台式机配置 | 已安装的 Lenovo IdeaPad Pro 5 14APH8 |
| 磁盘管理 | 仅在 <code>desktop</code> 导入 Disko 模块并安装 <code>disko</code> 包 | 不引入 Disko，只声明现有文件系统 |
| 磁盘布局 | 将 <code>/dev/disk/by-id/CHANGE_ME</code> 重新分区为 2 GiB ESP 和 Btrfs 系统分区，并创建独立的 <code>@root/swap</code> 子卷；NixOS 自动创建 64 GiB swapfile | 依赖已有 2 GiB <code>NIXBOOT</code> 与 <code>nixos</code> 标签；不创建分区，NixOS 自动创建 32 GiB swapfile |
| Btrfs 子卷 | Disko 创建 <code>@root</code>、<code>@nix</code>、<code>@home</code> 及快照子卷 | 挂载已有 <code>@root</code>、<code>@nix</code>、<code>@home</code>，初始化服务补齐独立的 <code>@root/swap</code> 子卷 |
| Windows 双启动 | Windows ESP 使用 PARTUUID <code>991a77db-c316-4f75-b9df-bc05e179a798</code>，并应位于不会被 Disko 清除的另一块磁盘上 | 同一 SSD 上的 Windows ESP 使用 <code>084dbc6c-e077-48f9-b6d5-ccd76d8f1d42</code> |
| 副屏服务 | 启用 <code>turing-screen</code> 模块与服务 | 不引入 <code>turing-screen</code> |
| 内置屏幕 | 无 EDID 覆盖 | 在 initrd 中加载校正 EDID，修复 2880×1800 面板的 120 Hz 模式 |
| Hyprland 输入 | <code>sensitivity = -0.25</code>、<code>scroll_factor = 0.5</code> | <code>sensitivity = 0.3</code>、<code>scroll_factor = 0.3</code> |
| Noctalia 默认栏 | 按会话选择布局，时钟显示月日和时分 | 按会话选择紧凑布局，保留网络、蓝牙和电池，时钟只显示时分 |

### 仓库结构

~~~text
.
├── .sops.yaml                        # GPG 与 Age 加密接收者规则
├── flake.nix                         # 输入、主机输出、检查与格式化器
├── flake.lock
├── hosts/
│   ├── desktop/
│   │   ├── default.nix               # 台式机入口、disko、turing-screen 与 Home Manager 接线
│   │   ├── disk-config.nix           # Disko 磁盘布局
│   │   └── hardware-configuration.nix # 台式机 AMD 硬件、64 GiB swapfile 与 ESP
│   └── laptop/
│       ├── default.nix               # 笔记本入口与 Home Manager 接线
│       ├── disk-config.nix           # 现有分区挂载声明
│       ├── hardware-configuration.nix # 笔记本 AMD 硬件、32 GiB swapfile、ESP 与 EDID
│       └── lenovo-14aph8-edid.hex    # 笔记本校正 EDID
├── modules/
│   ├── core.nix                      # 用户、Nix、内核、SSH 和系统工具
│   ├── desktop.nix                   # Wayland 会话、音频、蓝牙、输入法和字体
│   ├── limine.nix                    # Limine 双启动与 Secure Boot
│   ├── patches/                     # Limine 安装器补丁
│   ├── snapper.nix                   # root/home 快照配置，关闭自动创建和清理
│   ├── clash-verge.nix               # Clash Verge Rev 客户端与后台服务
│   ├── mihomo.nix                    # Mihomo 服务、TUN 与 MetaCubeXD
│   ├── secrets.nix                   # sops-nix Age 密钥来源
│   └── fonts.conf                    # Fontconfig 字体优先级
├── home/
│   ├── default.nix                   # Home Manager、应用、主题和用户服务
│   ├── hyprland.lua                  # Hyprland Lua 配置
│   ├── niri.kdl                      # niri 配置
│   ├── mango.nix                     # Mango 配置与可写 include 管理
│   ├── mango.conf                    # Mango 外观、标签、布局与快捷键
│   ├── umbriel.nix                   # Umbriel 配置、着色器池、堆叠聚焦服务与可写 include
│   ├── umbriel.toml                  # Umbriel 外观、多布局、暂存区与快捷键
│   ├── noctalia.nix                   # 按桌面会话选择的状态栏、插件和组件设置
│   ├── noctalia-templates.nix         # 桌面和应用模板的默认设置
│   ├── noctalia-app-themes.nix        # GTK、Kitty、Qt/KDE 主题消费端与首次初始化
│   ├── templates/                    # 首次登录的回退配色
│   ├── scripts/                      # 截图、niri、Umbriel 与 Zsh/Lua 脚本
│   └── zsh.nix                       # Zsh、Starship、fzf 和终端工具
└── packages/
    ├── default.nix                   # nixpkgs 尚未收录的上游 flake 软件
    └── patches/                      # 仍需保留的截图交互补丁
~~~

少于 10 行的脚本内嵌在对应配置或调用脚本中；其余脚本保存在各目录的 <code>scripts/</code> 下。

### 安装前修改

#### 主机名与用户名

在 <code>flake.nix</code> 中修改下列值：

~~~nix
let
  system = "x86_64-linux";
  hostname = "nixos";
  username = "ben";
in
~~~

- <code>hostname</code> 决定 <code>networking.hostName</code>（两台机器均为 <code>nixos</code>），Flake 输出名则分别为 <code>desktop</code> 和 <code>laptop</code>。构建与部署时通过 <code>.#desktop</code> 或 <code>.#laptop</code> 区分目标。
- <code>hosts/desktop</code> 与 <code>hosts/laptop</code> 分别是台式机和笔记本的源码目录，不会随主机名自动变化。
- <code>username</code> 会传给 NixOS 用户和 Home Manager 配置。修改后，还应检查 <code>home/default.nix</code> 中的 Git 姓名、邮箱、签名密钥及其他个人设置。
- 文档里的 <code>ben</code>、<code>desktop</code>、<code>laptop</code> 命令示例都要按实际情况替换。

#### 账户与密码

<code>modules/core.nix</code> 设置了 <code>users.mutableUsers = false</code>，root 与普通用户共用变量 <code>loginPasswordHash</code>。仓库当前保存的是弱密码 <code>q</code> 对应的哈希，只能视为占位符。安装前生成新哈希并替换它：

~~~bash
nix shell nixpkgs#mkpasswd -c mkpasswd -m sha-512
~~~

如需为 root 和普通用户使用不同密码，应拆分为两个哈希变量。OpenSSH 当前已启用而防火墙关闭，也应在部署前按目标网络调整 <code>services.openssh</code>、认证方式和 <code>networking.firewall</code>。

#### CPU、显卡与笔记本面板

<code>hosts/desktop/hardware-configuration.nix</code> 与 <code>hosts/laptop/hardware-configuration.nix</code> 假定 AMD CPU 与 AMDGPU：启用了 <code>kvm-amd</code>、AMD 微码、AMDGPU initrd KMS 以及 32 位图形支持。Intel、NVIDIA 或不同硬件必须据实调整。

<code>laptop</code> 目标额外加载 Lenovo IdeaPad Pro 5 14APH8 的校正 EDID。只有对应的 2880×1800 面板需要这组设置；其他设备应移除 EDID 固件构建、<code>drm.edid_firmware</code> 内核参数和相关固件路径。

#### Windows ESP

Limine 通过 Windows ESP 的 GPT PARTUUID 定位 Windows Boot Manager。用以下命令确认实际值，再修改对应主机的 <code>hardware-configuration.nix</code> 中的 <code>boot.loader.limine.windowsEfiPartuuid</code>：

~~~bash
lsblk -o PATH,SIZE,FSTYPE,LABEL,PARTUUID,PARTLABEL,MOUNTPOINTS
~~~

这里需要的是分区的 PARTUUID，不是文件系统 UUID。安装前还应备份 BitLocker 恢复密钥和重要数据；双启动设备建议在 Windows 中关闭“快速启动”，并在分区或修改启动密钥前暂停 BitLocker。

### 部署前必须检查

不要在未检查下列项目时直接部署：

1. 已替换默认密码哈希，并审阅主机名、用户名、Git 身份和 sops 接收者。
2. OpenSSH 已启用，而防火墙被关闭；目标网络和 SSH 认证策略必须可接受。
3. <code>desktop</code> 的 Disko 设备不再是 <code>/dev/disk/by-id/CHANGE_ME</code>，且确认目标磁盘允许被完全清除。
4. <code>laptop</code> 的磁盘标签和根、nix、home 子卷都已存在；初始化服务只补齐 <code>/swap</code> 子卷，并需要足够的磁盘空间创建 32 GiB swapfile。
5. Windows ESP PARTUUID 与当前机器一致，Windows ESP 没有被误选为 Disko 目标。
6. 仅在匹配的 Lenovo 面板上启用 <code>laptop</code> EDID 覆盖。
7. Limine 会安装到 NixOS 的 ESP，并注册 UEFI 启动项。
8. 已准备可启动安装介质、完整备份，以及必要时的固件/BitLocker 恢复手段。

### 选择与验证目标

~~~bash
git clone https://github.com/luobolong/nixos-config.git
cd nixos-config

nix flake check
nix build .#nixosConfigurations.desktop.config.system.build.toplevel --no-link
# 或
nix build .#nixosConfigurations.laptop.config.system.build.toplevel --no-link
~~~

Flake 只会读取 Git 已跟踪或已加入索引的新文件；新增本地配置文件后，应明确执行 <code>git add 文件路径</code> 再验证。

### 安装步骤

以下流程假定安装介质以 UEFI 模式启动。先连接网络并确认当前环境：

~~~bash
sudo systemctl start NetworkManager
nmtui
test -d /sys/firmware/efi && echo UEFI || echo "不是 UEFI 模式"
~~~

#### desktop：使用 Disko 安装到新磁盘

> **警告：** 此流程会销毁 <code>hosts/desktop/disk-config.nix</code> 指向的整块磁盘。它不适用于在同一磁盘上保留现有 Windows 分区。当前 <code>desktop</code> 假定 Windows ESP 位于另一块不会被 Disko 操作的磁盘。

1. 查看稳定设备路径，按容量、型号和序列号反复确认目标磁盘：

   ~~~bash
   ls -l /dev/disk/by-id/
   lsblk -o PATH,SIZE,MODEL,SERIAL,FSTYPE,LABEL,PARTUUID,MOUNTPOINTS
   ~~~

2. 把 <code>hosts/desktop/disk-config.nix</code> 中的 <code>/dev/disk/by-id/CHANGE_ME</code> 改成确认过的完整 by-id 路径。默认布局是 2 GiB ESP，以及使用其余空间的 Btrfs 分区；独立的 <code>@root/swap</code> 子卷位于 <code>/swap</code>，NixOS 在首次启动或切换配置时自动创建 64 GiB 的 <code>/swap/swapfile</code>。

3. 再次检查配置，然后执行 Disko 的销毁、格式化与挂载模式：

   ~~~bash
   nix flake check
   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- \
     --mode destroy,format,mount ./hosts/desktop/disk-config.nix
   findmnt -R /mnt
   ~~~

4. 确认 <code>/mnt</code>、<code>/mnt/nix</code>、<code>/mnt/home</code> 和 <code>/mnt/boot</code> 均来自目标磁盘后安装：

   ~~~bash
   sudo nixos-install --flake .#desktop --no-root-passwd
   sudo reboot
   ~~~

Disko 的上游 Quickstart 同样明确说明该流程会擦除磁盘，且不支持双启动布局；执行前请阅读 [Disko Quickstart](https://github.com/nix-community/disko/blob/master/docs/quickstart.md)。

<code>desktop</code> 的已有安装从 swap 分区迁移时，直接运行 <code>sudo nixos-rebuild switch --flake .#desktop</code> 即可创建 swap 子卷和文件；无需重新运行 Disko，也不会删除旧分区。独立的 swap 子卷不会进入 Snapper 根快照。重启到新配置后，systemd 通过 UEFI 的 <code>HibernateLocation</code> 自动记录休眠设备和文件偏移，无需硬编码 <code>resume_offset</code>。

<code>desktop</code> 台式机的完整迁移、休眠验证、显式 offset 备用配置及回退步骤见 [swapfile 与休眠教程](docs/swapfile-hibernation.md)。教程也说明了 Secure Boot / lockdown 检查和旧分区空间的处理。

#### laptop：在 Windows 磁盘的空闲空间中手工安装

此目标不会运行 Disko。它假定 Windows 已使用 UEFI/GPT，并只在预留的未分配空间中新增以下分区：

| 分区 | 大小 | 格式/标签 | 用途 |
|---|---:|---|---|
| NixOS ESP | 2 GiB | FAT32，<code>NIXBOOT</code> | <code>/boot</code> 与 Limine 启动文件 |
| 系统分区 | 剩余空间 | Btrfs，<code>nixos</code> | root、nix、home 子卷 |

交换与休眠使用独立 <code>/swap</code> 子卷中的 32 GiB <code>/swap/swapfile</code>，由 NixOS 在首次启动或配置切换时自动创建，无需单独的 swap 分区。

1. 找出目标磁盘，在 Windows 已释放的空闲空间中创建两个新分区。不要格式化 Windows ESP、MSR、系统或恢复分区：

   ~~~bash
   ls -l /dev/disk/by-id/
   lsblk -o PATH,SIZE,MODEL,FSTYPE,LABEL,PARTUUID,PARTLABEL,MOUNTPOINTS
   sudo cfdisk /dev/disk/by-id/DEVICE
   ~~~

2. 只格式化刚创建的两个新分区，把示例设备名替换为实际路径：

   ~~~bash
   sudo mkfs.fat -F 32 -n NIXBOOT /dev/NEW_ESP
   sudo mkfs.btrfs -f -L nixos /dev/NEW_BTRFS
   ~~~

3. 创建配置需要的 Btrfs 子卷：

   ~~~bash
   sudo mount -o subvolid=5 /dev/disk/by-label/nixos /mnt
   sudo btrfs subvolume create /mnt/@root
   sudo btrfs subvolume create /mnt/@root/.snapshots
   sudo btrfs subvolume create /mnt/@root/swap
   sudo btrfs subvolume create /mnt/@nix
   sudo btrfs subvolume create /mnt/@home
   sudo btrfs subvolume create /mnt/@home/.snapshots
   sudo umount /mnt
   ~~~

4. 按配置挂载系统：

   ~~~bash
   sudo mount -o subvol=@root,compress=zstd,noatime /dev/disk/by-label/nixos /mnt
   sudo mkdir -p /mnt/nix /mnt/home /mnt/boot
   sudo mount -o subvol=@nix,compress=zstd,noatime /dev/disk/by-label/nixos /mnt/nix
   sudo mount -o subvol=@home,compress=zstd,noatime /dev/disk/by-label/nixos /mnt/home
   sudo mount -o umask=0077 /dev/disk/by-label/NIXBOOT /mnt/boot
   findmnt -R /mnt
   ~~~

5. 临时挂载原有 Windows ESP，确认启动文件和 PARTUUID；不要在此步骤格式化它：

   ~~~bash
   sudo mkdir -p /mnt/windows-esp
   sudo mount /dev/WINDOWS_ESP /mnt/windows-esp
   test -f /mnt/windows-esp/EFI/Microsoft/Boot/bootmgfw.efi
   lsblk -no PARTUUID /dev/WINDOWS_ESP
   sudo umount /mnt/windows-esp
   ~~~

6. 将得到的 PARTUUID 写入 <code>hosts/laptop/hardware-configuration.nix</code>，确认标签和子卷无误后安装：

   ~~~bash
   ls -l /dev/disk/by-label/NIXBOOT
   ls -l /dev/disk/by-label/nixos
   sudo btrfs subvolume list /mnt
   sudo nixos-install --flake .#laptop --no-root-passwd
   sudo reboot
   ~~~

已有笔记本安装应用新配置后，旧 swap 分区不再由配置启用。验证命令与休眠步骤见 [笔记本 swapfile 迁移说明](docs/swapfile-hibernation.md#laptop-swapfile)。配置切换不会删除磁盘上的旧分区或自动扩容 Btrfs。

全新安装且固件尚未信任本机签名密钥时，保持 Secure Boot 关闭直到手动注册密钥。已有受信任密钥的机器可沿用当前设置。

### 应用配置

在已经运行 NixOS 的目标机器上：

~~~bash
sudo nixos-rebuild switch --flake .#desktop
# 或
sudo nixos-rebuild switch --flake .#laptop
~~~

如果只想生成下一次启动使用的系统，而不立即切换：

~~~bash
sudo nixos-rebuild boot --flake .#desktop
# 或
sudo nixos-rebuild boot --flake .#laptop
~~~

Limine 启用 <code>remember_last_entry</code>，默认选择上次启动的菜单项；无有效记录时回退到 <code>NixOS</code>。<code>NixOS (All generations)</code> 默认折叠，展开后可以选择保留的代次。<code>Windows Boot Manager</code> 从 Windows 自己的 EFI 分区启动。

### Secure Boot

Limine 安装时使用 <code>/var/lib/sbctl</code> 中的密钥签名，并将启动配置的哈希写入已签名的 EFI 文件。迁移时可以沿用固件已信任的 sbctl 密钥，保留当前的 Secure Boot 设置。首次迁移可用 <code>sudo nixos-rebuild boot --flake .#desktop</code>（或 <code>.#laptop</code>）安装下一次启动使用的配置。检查签名和固件启动顺序：

~~~bash
sudo sbctl verify
sudo efibootmgr -v
~~~

先确认 Limine 中的 NixOS、历史代次与 Windows 都能启动，再清理旧引导文件和固件启动项。

全新安装时，Limine 会在安装阶段生成缺失的 sbctl 密钥。固件注册需要手动操作。保留 BitLocker 恢复密钥，在固件 Setup Mode 下用 <code>sudo sbctl enroll-keys --microsoft</code> 注册本机密钥并保留 Microsoft 证书，然后启用 Secure Boot。不要将 <code>/var/lib/sbctl</code> 私钥提交到仓库。

### 首次登录检查

首次进入图形会话后建议逐项确认：

- 在 Noctalia Greeter 中分别启动一次 Hyprland、niri、Mango 和 Umbriel，确认登录、锁屏、退出及重登正常。
- 在对应会话运行 <code>hyprctl monitors</code>、<code>niri msg outputs</code>、<code>mmsg get all-monitors</code> 或 <code>umbriel outputs</code>；<code>laptop</code> 还应确认内屏存在 2880×1800@120 Hz 模式。
- 使用 <code>journalctl -b -k | grep -Ei 'edid|displayid|amdgpu'</code> 检查 EDID 与 AMDGPU 日志。
- 用 <code>Ctrl + Space</code> 切换 Fcitx5/Rime，并用 <code>F4</code> 选择雾凇拼音方案；候选窗异常时可运行 <code>fcitx5 -r</code> 和 <code>fcitx5-configtool</code>。
- 检查 <code>systemctl --user --failed</code> 和 <code>systemctl --user status noctalia</code>，确认 Noctalia 等用户服务没有失败。
- 完全退出 QQ（包括托盘）后，从「QQ（Wayland修复版）」启动，检查剪贴板、屏幕共享和截图；可运行 <code>linuxqq-wayland-fix --doctor</code> 自检。
- 首次使用 Claude Code 或 Codex 前，在 CC Switch 中添加并启用对应的 API 供应商；配置本身不保存这些服务的令牌。
- Gemini CLI 已迁移为 Antigravity CLI。运行 <code>agy</code>，按首次启动提示登录 Google 账号并导入需要的旧 Gemini 配置。
- 从应用菜单启动「Antigravity」桌面应用，或在终端运行 <code>antigravity</code>。
- 首次运行 <code>nvim</code>，让 AstroNvim 完成插件初始化。
- 再次确认 <code>sudo sbctl status</code>、Windows 启动项、音频、蓝牙、挂起与恢复。

### 日常维护

~~~bash
# 格式化 Nix 文件
nix fmt

# 完整 Flake 检查
nix flake check

# 只验证 Home Manager 生成（以 desktop 为例，笔记本替换为 laptop）
nix build .#nixosConfigurations.desktop.config.home-manager.users.ben.home.activationPackage --no-link

# 统一更新 nixpkgs 和上游 flake；提交前应审阅 flake.lock
nix flake update
sudo nixos-rebuild switch --flake .#desktop
# 或在笔记本上：
# sudo nixos-rebuild switch --flake .#laptop

# 查看新旧系统闭包差异
nix build .#nixosConfigurations.desktop.config.system.build.toplevel
nvd diff /run/current-system result
~~~

软件来源顺序为 **nixpkgs → 项目上游 flake → 必要的本地修补**。ChatGPT、Codex、Claude Code、DeepSeek Harness、Noctalia、雾凇拼音及 OBS Bilibili 插件均使用同一份锁定的 nixpkgs。AudioMonitor、bili-danmaku-tui、Turing Screen 和 QQ Wayland 修复使用项目 flake，并让其 nixpkgs 输入跟随系统。更新统一通过 `nix flake update`，不再保留独立安装器、重复包定义和应用专用更新脚本。会话 PATH 优先选择 Nix 用户配置中的命令，之后才查找 `~/.local/bin`，避免旧的独立安装版本抢占。

Codex 和 ChatGPT 的 Tectonic 辅助程序 在锁定的 nixpkgs 中已自带所需的系统库，官方缓存也提供构建产物，因此不再覆盖，直接二进制替换。CC Switch 3.16.5 仍缺少 rusqlite 需要的系统 SQLite，构建会以 `cannot find -lsqlite3` 失败且没有缓存产物，所以 `modules/core.nix` 只保留这一处依赖补丁；nixpkgs 补齐后即可删除。AudioMonitor 上游 flake 仍调用已删除的图标生成脚本，因此保留一处安装修正。截图拖动阈值、只读配置下的 Noctalia 模板钩子、Mango 会话及门户处理仍有实际用途；它们属于当前功能所需的配置，不能仅因使用了覆盖或脚本就删除。Spotify 与 ChatGPT 桌面版基于 Electron，而 <code>NIXOS_OZONE_WL</code> 在此环境只覆盖登录 shell，因此二者的启动包装显式传入 Wayland ozone 参数，避免回退到 XWayland。

系统已关闭自动 Nix 垃圾回收，但仍每周执行 store 优化。Snapper 的 <code>root</code>（<code>/</code>）和 <code>home</code>（<code>/home</code>）配置在 <code>modules/snapper.nix</code> 中定义，关闭自动创建和所有自动清理算法，不设置快照保留数量策略。时间线和清理定时器不随系统启动，开机快照和自动备份任务也不启用；快照创建和删除由用户通过 Btrfs Assistant 或 Snapper 手动操作。若修改了用户名或主机名，请同步替换上述属性路径。

### 数据与备份

root 与 Home 使用独立的持久化 Btrfs 子卷，<code>XDG_PROJECTS_DIR</code> 指向 <code>~/Workspace</code>。可用以下命令检查空间和快照：

~~~bash
sudo btrfs filesystem usage /
snapper list-configs
snapper -c root list
snapper -c home list
systemctl list-timers 'snapper-*'
~~~

<code>root</code>/<code>home</code> 配置及配置列表由 Nix 生成；修改配置参数应编辑 <code>modules/snapper.nix</code> 并重建系统。Btrfs Assistant 和 Snapper 可用于手动创建、查看和删除快照。

Snapper 快照便于本机回滚，但不能替代异机备份。至少应单独备份用户数据、未提交的本地配置、<code>/var/lib/sbctl</code> Secure Boot 密钥，以及用于解密 sops secret 的主机 SSH Ed25519 私钥；这些私钥都不得进入公开仓库。

### 桌面与用户环境

| 类别 | 配置 |
|---|---|
| 会话 | Noctalia Greeter 可选择 Hyprland、niri、Mango 或 Umbriel；Mango 与 Umbriel 均原生管理 graphical-session 生命周期 |
| Shell | Zsh vi mode、共享历史、fzf、zoxide、eza、bat、lf |
| 提示符 | Starship，显示系统、目录、Git 状态和语言版本 |
| 终端 | Kitty，JetBrains Mono Nerd Font，Noctalia 动态配色，90% 透明度 |
| 文件管理器 | Luciole（默认，启用 GVfs 以支持回收站与远程目录）；保留 Dolphin + Fusion，紧凑工具栏和右侧信息面板 |
| 启动器/栏/通知 | Noctalia，栏字体为 JetBrains Mono Nerd Font；禁用 Mako 及旧式网络/蓝牙托盘自启动 |
| 输入法 | Fcitx5 + Rime Ice，横向候选框，每页 7 个候选词 |
| 主题 | Noctalia 动态配色、Papirus Dark、Bibata Modern Ice 光标 |
| 编辑器 | AstroNvim 模板、绝对行号；VS Code 与 JetBrains IDE |
| 默认程序 | Kitty 终端、Luciole 目录（含 `FileManager1` 服务）、Firefox 网页、VS Code 文本、Okular PDF、Gwenview 图片、mpv 音视频、Ark 压缩包 |
| 音频 | PipeWire 的 ALSA、32 位 ALSA 与 PulseAudio 兼容层 |
| Wayland | GTK portal、Mango 的 wlr 门户、Umbriel 专用门户、wl-clipboard、Satty、grim/slurp、nwg-displays、wlr-randr |
| 网络代理 | 从应用菜单打开 Clash Verge Rev，或运行 `clash-verge`。客户端默认不随登录启动。 |

Clash Verge Rev 通过后台服务管理自己的代理内核。以下命令仅用于单独运行 Mihomo 和 MetaCubeXD。

运行 `sudo systemctl start mihomo`，然后打开 [MetaCubeXD](http://127.0.0.1:9090/ui/)。默认的 HTTP/SOCKS 代理地址是 `127.0.0.1:7890`。首次应用系统配置时，如果 `/etc/mihomo/config.yaml` 不存在，系统会创建仅 root 可读、默认直连的配置。可用 `sudoedit /etc/mihomo/config.yaml` 编辑订阅、规则与 `tun.enable`，保存后运行 `sudo systemctl restart mihomo`。如果配置了 `secret`，请在面板里填入该值。

常用桌面应用包括 Firefox、Spotify、QQ、LocalSend、OBS Studio、Cheese、Mission Center、Pavucontrol、AudioMonitor、ChatGPT、Okular、Gwenview、Ark、VS Code、IntelliJ IDEA、DataGrip 和 GoLand。

开发与维护工具包括 GCC、CMake、Make、pkg-config、Node.js、Python、OpenJDK 25、Lua language server、nil、nixfmt、ShellCheck、Codex、Claude Code、DeepSeek Harness、sops、nh、nvd 和 nix-output-monitor。

系统字体覆盖 Inter、Source Serif、Noto CJK/Emoji、Sarasa Gothic、Ioskeley Mono（Term Nerd Font）、Cousine Nerd Font 和 JetBrains Mono Nerd Font。

### Noctalia 状态栏

<code>home/noctalia.nix</code> 通过 Noctalia 的 <code>[include]</code> 和 <code>$XDG_CURRENT_DESKTOP</code> 在登录时选择一条栏。每条栏都有独立的组件顺序，同名组件共享设置。内置与插件面板（Control Center、Wallpaper、Session、Video Wallpaper、Umbriel Companion、Umbriel Displays、Lyrics）默认设为 <code>floating</code>，避免透明状态栏下附着面板出现顶部外扩弧角；Control Center 保持 <code>control_center_position = "auto"</code> 并启用 <code>open_near_click_control_center = true</code>（同时为 Wallpaper 和 Video Wallpaper 开启就近弹出），使点击顶栏组件时在按钮下方就近弹出，而 <code>Super + Shift + A</code> 通过 <code>noctalia-control-center-centered</code> 居中浮动弹出；<code>panel_overlap = -2</code> 仅在手动改回附着面板时生效。

| 会话 | 栏名 | 左侧 | 中间 |
|---|---|---|---|
| Umbriel | <code>umbriel</code> | Umbriel Companion、Settings、Wallpaper、Video Wallpaper、Active Window | Unified Taskbar、Umbriel Scratchpad |
| niri | <code>niri</code> | Settings、Wallpaper、Video Wallpaper、Active Window | Unified Taskbar |
| Hyprland、Mango | <code>hyprland</code>、<code>mango</code> | Settings、Wallpaper、Video Wallpaper、Active Window | Workspaces |

右侧默认依次为 Tray、Volume、Notifications、Clock、Session，时钟格式为 <code>{:%m/%d %H:%M}</code>；<code>laptop</code> 使用紧凑布局，右侧依次为 Tray、Network、Bluetooth、Volume、Battery、Notifications、Clock、Session，时钟格式为 <code>{:%H:%M}</code>。另默认启用 Bitwarden、Keybind Cheatsheet、Lyrics、Umbriel Displays 和 Umbriel Keybinds。Home Manager 安装 Bitwarden 所需的 <code>bw</code>，账户需自行登录。

Noctalia 界面保存的设置优先，使用对应栏的 Reset 可恢复声明式默认值。从旧版升级时，如果 <code>~/.local/state/noctalia/settings.toml</code> 仍有 <code>[bar.default]</code> 且尚无 <code>[bar.umbriel]</code>，先备份文件，再将旧节名改成 <code>[bar.umbriel]</code>，避免出现第二条栏。

### Noctalia 应用动态配色

GTK3/GTK4、Kitty、Qt 与 KDE 配色由 <code>home/noctalia-app-themes.nix</code> 接入，相关模板默认开启，可在 Noctalia 中自行关闭。字体、字号、Papirus 图标、Kitty 90% 透明度及 Dolphin 的紧凑布局保持原有设置。

- GTK3 安装并选择 <code>adw-gtk3-dark</code>。GTK3/GTK4 的 CSS 导入交由 Noctalia 钩子维护，两项可独立开关；关闭模板时移除导入并保留其他用户样式。GTK4 不额外注入 GTK3 基础主题。
- Kitty 主配置声明 <code>include themes/noctalia.conf</code>。为 Noctalia 提供仅读取配置并发送重载信号的应用钩子，避免原生钩子对只读 <code>kitty.conf</code> 执行 <code>touch</code>；关闭模板时清空可写配色并重载。桌面模板的撤销钩子同样保留受管理的 include，仅清理动态配色；使用 nixpkgs 的 Noctalia 包。
- Qt5/Qt6 使用自带的 <code>Fusion</code> 样式，qt5ct/qt6ct 选择各自的 <code>colors/noctalia.conf</code>。额外开启 <code>kcolorscheme</code>，由 Noctalia 合并配色到可写的 <code>kdeglobals</code> 并通知 KDE 应用，保留图标、终端和禁用钱包设置。
- Dolphin 使用 Fusion 控件与标准背景，窗口整体透明度由桌面规则控制。Qt/KDE 均使用 Noctalia 内置模板，无需 Kvantum 底稿、颜色转换脚本或自定义 SVG 模板。

激活时仅为缺失的 Kitty、Qt 与 KDE 动态文件写入 Catppuccin Mocha 回退配色，避免首次登录找不到主题。已有动态配色不会被重建覆盖。GTK 配色由 Noctalia 在应用模板时生成。之后 Noctalia 随当前主题更新这些可写文件；部分 Qt 应用可能需要重新打开才能刷新全部控件。接入机制参考 [Noctalia GTK/Qt 文档](https://docs.noctalia.dev/noctalia/templates/official/gtk-qt/)。

### Hyprland 快捷键

Hyprland、niri 和 Mango 统一使用 Noctalia 的 [Keybind Cheatsheet](https://noctalia.dev/plugins/community/keybind-cheatsheet) 插件，按 <code>Super + /</code> 打开或关闭。快捷键说明和分类直接写在各自配置中，以中英双语显示，支持中文或英文搜索（例如“截图”或“screenshot”）。速查表用于查看绑定；应用启动使用 <code>Super + A</code>。

<code>Super + A</code> 直接调用 <code>noctalia msg panel-toggle launcher</code>。

修改并重载桌面配置后，可运行以下命令刷新速查表缓存：

~~~bash
noctalia msg plugin kenn/keybind-cheatsheet:data all refresh
~~~

#### 窗口、焦点与应用

| 快捷键 | 动作 |
|---|---|
| <code>Super + Q</code> / <code>Alt + F4</code> | 关闭活动窗口 |
| <code>Super + Alt + F4</code> | 强制终止活动窗口 |
| <code>Super + W</code> | 切换浮动 |
| <code>Super + Shift + W</code> | 设为浮动并切换置顶 |
| <code>Super + Ctrl + W</code> | 切换已浮动窗口的置顶（pin） |
| <code>Super + G</code> | 切换窗口组 |
| <code>Super + Shift + G</code> | 切换窗口间隙与圆角（0 与默认 5/10px、10px 圆角） |
| <code>Super + Ctrl + H</code> / <code>Super + [</code> | 切换组内上一个窗口 |
| <code>Super + Ctrl + L</code> / <code>Super + ]</code> | 切换组内下一个窗口 |
| <code>Super + J</code> | 切换 Dwindle 分割方向 |
| <code>Super + D</code> / <code>Shift + F11</code> | 切换全屏 |
| <code>Super + M</code> | 切换最大化 |
| <code>Super + 方向键</code> | 按方向移动焦点 |
| <code>Super + Ctrl + Shift + 方向键</code> | 按方向移动窗口 |
| <code>Super + Shift + 方向键</code> | 以 50 px 步长缩放窗口 |
| <code>Super + 鼠标左键</code> / <code>Super + Z</code> | 拖动窗口 |
| <code>Super + 鼠标右键</code> / <code>Super + X</code> | 调整窗口大小 |
| <code>Alt + Tab</code> | 打开 Noctalia 窗口切换器 |
| <code>Super + L</code> | 使用 Hyprlock 锁屏 |
| <code>Super + Alt + Z</code> | 在 1× 与 2× 指针居中缩放之间切换 |
| <code>Super + Alt + =/-</code> | 以 0.25× 步长增加/降低屏幕放大倍率，支持长按 |
| <code>Super + Alt + 0</code> | 恢复屏幕原始倍率（1×） |
| <code>Super + Alt + 滚轮</code> | 以 0.25× 步长调整屏幕缩放 |
| <code>Super + T/E/C/B/F</code> | 打开 Kitty / Luciole / VS Code / Firefox |
| <code>Ctrl + Shift + Escape</code> | 打开 Mission Center |
| <code>Super + A/V</code>、<code>Super + Shift + A</code> | 打开 Noctalia 启动器 / 剪贴板 / 控制中心（居中浮动） |
| <code>Super + /</code> | 打开 Noctalia 快捷键速查表（支持中英文搜索） |

窗口组标签使用 Noctalia 主题背景色，标题字号为 10，标签高度为 20。

#### 工作区与手势

| 快捷键或手势 | 动作 |
|---|---|
| <code>Super + 1..9/0</code> | 切换到工作区 1..9/10 |
| <code>Super + Shift + 1..9/0</code> | 把窗口移到工作区并跟随 |
| <code>Super + Ctrl + Down</code> | 切换到空工作区 |
| <code>Super + Ctrl + Left/Right</code> | 切换到前一个/后一个相对工作区 |
| <code>Super + Alt + Ctrl + Left/Right</code> | 把窗口移到相对工作区并跟随 |
| <code>Super + 外接鼠标滚轮</code> | 在已有工作区之间切换；触控板不触发 |
| <code>Super + S</code> | 切换特殊工作区 S |
| <code>Super + Shift + S</code> | 把窗口移到 S 并跟随 |
| <code>Super + Alt + S</code> | 把窗口静默移到 S |
| 三指水平滑动 | 一次切换一个工作区；滑过末尾可进入新建的空工作区 |
| 四指滑动 | 拖动活动窗口 |
| 四指捏合 / 张开 | 取消最大化 / 切换最大化 |

#### 截图

| 快捷键 | 动作 |
|---|---|
| <code>Super + Shift + P</code> | 取色并复制 |
| <code>Super + P</code> | 选区截图 |
| <code>Super + Ctrl + P</code> | 冻结画面后选区截图 |
| <code>Super + Alt + P</code> | 当前输出截图 |
| <code>Print</code> | 全部输出截图 |

Hyprland、niri、Mango 和 Umbriel 共用 <code>screenshot</code> 脚本，按当前会话自动选择截图后端。截图流程参考 [HyDE](https://github.com/HyDE-Project/HyDE/blob/master/Configs/.local/lib/hyde/screenshot.sh)：先复制原图到剪贴板，再打开 Satty 标注。Hyprland 选区时也可以单击窗口完成截图；点击时任一方向移动不超过 5 个逻辑像素仍保留窗口选择，超过后才开始框选。

在 Satty 中，<code>Enter</code> / <code>Ctrl + C</code> 复制编辑结果并退出，<code>Ctrl + S</code> 保存到 XDG 图片目录的 <code>Screenshots</code> 子目录并退出，保存后显示通知。仅复制不会自动写入文件；直接关闭编辑器时，剪贴板仍保留原图。

脚本兼容 HyDE 的 <code>s</code>（选区）、<code>sf</code>（冻结选区）、<code>m</code>（当前输出）、<code>p</code>（全部输出）模式，例如 <code>screenshot sf</code>。追加 <code>--no-annotate</code> 可直接复制并保存，追加 <code>--no-notify</code> 可关闭通知；原有参数及快捷键继续可用。

音量增加、降低、静音和亮度键在锁屏时仍可用；音量与亮度按 5% 调整，并支持按住重复。

### niri 快捷键

#### 窗口、方向操作与显示器

| 快捷键 | 动作 |
|---|---|
| <code>Super + Q</code> / <code>Alt + F4</code> | 关闭窗口 |
| <code>Super + W</code> | 切换浮动 |
| <code>Super + Shift + V</code> | 在浮动层和平铺层之间切换焦点 |
| <code>Super + Shift + F</code> / <code>Super + F11</code> | 切换全屏 |
| <code>Super + F</code> | 最大化列 |
| <code>Super + M</code> | 将窗口最大化到可用边缘 |
| <code>Super + Backslash</code> | 切换列标签显示 |
| <code>Super + Alt + L</code> | 使用 Noctalia 锁屏 |
| <code>Alt + Tab</code> / <code>Alt + Shift + Tab</code> | 使用 niri 原生窗口切换器正向/反向切换（含实时预览） |
| <code>Super + Tab</code> | 返回上一个工作区 |
| <code>Super + Escape</code> | 切换快捷键抑制 |
| <code>Super + Shift + E</code> | 退出 niri |
| <code>Super + 方向键</code> | 浮动窗口移动 50 px；平铺窗口按方向切换焦点 |
| <code>Super + H/J/K/L</code> | 按方向切换焦点 |
| <code>Super + Ctrl + 方向键</code> / <code>Super + Ctrl + H/J/K/L</code> | 左右移动列或上下移动列内窗口 |
| <code>Super + Shift + 方向键</code> | 浮动窗口缩放 50 px；平铺窗口按方向切换显示器 |
| <code>Super + Shift + H/J/K/L</code> | 按方向切换显示器 |
| <code>Super + Ctrl + Shift + 方向键</code> / <code>H/J/K/L</code> | 把列移到对应显示器 |

智能方向脚本会先读取焦点窗口类型。对浮动窗口执行移动或缩放时，它使用同一次查询捕获的窗口 ID，避免焦点在 IPC 请求之间变化时误操作其他窗口。

#### 动态工作区与滚动布局

| 快捷键 | 动作 |
|---|---|
| <code>Super + 1..9/0</code> | 聚焦动态索引 1..9/10 |
| <code>Super + Shift + 1..9/0</code> | 把当前列移到对应索引 |
| <code>Super + PageDown/PageUp</code> / <code>Super + U/I</code> | 聚焦下一个/上一个工作区 |
| <code>Super + Ctrl + PageDown/PageUp</code> / <code>Super + Ctrl + U/I</code> | 把列移到相邻工作区 |
| <code>Super + Shift + PageDown/PageUp</code> / <code>Super + Shift + U/I</code> | 重排当前工作区 |
| <code>Super + 滚轮</code> | 切换工作区 |
| <code>Super + Ctrl + 滚轮</code> | 把列移到相邻工作区 |
| <code>Super + O</code> | 切换概览 |
| <code>Super + R</code> / <code>Super + Shift + R</code> | 正向/反向循环预设列宽 |
| <code>Super + Ctrl + R</code> | 重置窗口高度 |
| <code>Super + -/=</code> | 以 10% 调整列宽 |
| <code>Super + Shift + -/=</code> | 以 10% 调整窗口高度 |
| <code>Super + [/]</code> | 向左/右并入或弹出窗口 |
| <code>Super + ,/.</code> | 并入右侧窗口 / 弹出列底部窗口 |
| <code>Super + Home/End</code> | 聚焦第一列/最后一列 |
| <code>Super + Ctrl + Home/End</code> | 把列移到最前/最后 |
| <code>Super + G</code> / <code>Super + Ctrl + G</code> / <code>Super + Shift + G</code> | 居中当前列 / 居中完整可见列 / 切换窗口间隙与圆角 |
| <code>Super + Ctrl + F</code> | 把列扩展到剩余宽度 |
| <code>Super + /</code> | 打开 Noctalia 快捷键速查表（支持中英文搜索） |

应用启动和截图快捷键与 Hyprland 基本一致：<code>Super + T/E/C/B</code>、<code>Super + A/V</code>、<code>Super + Shift + A</code>、<code>Ctrl + Shift + Escape</code> 以及同一组 <code>P</code>/<code>Print</code> 截图键。niri 另外配置了麦克风静音、Playerctl 播放控制和锁屏状态下可用的媒体/亮度键。

### Mango 快捷键与布局

使用锁定的 nixpkgs 中的 Mango 0.18.2，无需额外 Flake 输入。在 Noctalia Greeter 选择 **Mango** 登录。Mango 导入 Wayland/IPC 环境并启动自带的 <code>mango-session.target</code>，带起 Noctalia、Fcitx5、认证代理和桌面门户；退出时清理图形会话。配置语法可参考 [Mango 官方文档](https://mangowm.github.io/docs/)。

Noctalia 的内置模板总开关、<code>hyprland</code>、<code>niri</code>、<code>mango</code>、<code>umbriel</code> 桌面模板，以及 <code>gtk3</code>、<code>gtk4</code>、<code>kitty</code>、<code>qt</code>、<code>kcolorscheme</code>、<code>luciole</code>、<code>btop</code> 应用模板默认开启，仅选择当前安装的应用和桌面。<code>noctalia-templates.nix</code> 仅提供默认值，Noctalia 界面保存的设置优先，不会在启动、重建或设置变化时自动恢复开关。Mango 显式设置 <code>auto_reload_config=1</code>，读取可写的 <code>~/.config/mango/noctalia.conf</code>，主题更新会自动重载，无需 Noctalia 修改受管理的主配置。模板机制见 [Noctalia 官方 Mango 文档](https://docs.noctalia.dev/noctalia/templates/official/mango/)。

默认所有标签使用半屏宽滚动布局，延续 niri 的 1/3、1/2、2/3 预设列宽，并加入整屏列宽。每个标签分别保留布局，<code>Super + Space</code> 在滚动、主从、居中主从、单窗标签页、网格与螺旋布局间轮换。外观沿用 10px 圆角、2px 边框、5/10px 间距、Kitty/Dolphin/Luciole 透明效果及 Noctalia 动态配色。

| 快捷键 | 动作 |
| --- | --- |
| <code>Super + T/E/C/B</code>、<code>Super + A/V</code>、<code>Super + Shift + A</code> | Kitty/Luciole/VS Code/Firefox、启动器/剪贴板/控制中心 |
| <code>Super + Q/W/M</code> | 关闭 / 浮动 / 最大化 |
| <code>Super + Shift + F</code> / <code>Super + F11</code> | 全屏 |
| <code>Super + Alt + L</code>、<code>Super + Shift + E</code> | Noctalia 锁屏 / 退出 Mango |
| <code>Alt + Tab</code> / <code>Alt + Shift + Tab</code> | 原生跨显示器窗口切换器 |
| <code>Super + 方向键</code> 或 <code>H/J/K/L</code> | 方向焦点 |
| <code>Super + Ctrl + 方向键</code> | 移动平铺窗口 |
| <code>Super + Shift + 方向键</code> | 调整窗口大小 |
| <code>Super + Shift + H/J/K/L</code> | 切换显示器 |
| <code>Super + Ctrl + Shift + 方向键</code> | 移动窗口到显示器 |
| <code>Super + 1…0</code> / 加 <code>Shift</code> | 查看标签 1–10 / 移动窗口并跟随 |
| <code>Super + Ctrl + 1…0</code> | 将标签加入当前视图或移除，可同时查看多个标签 |
| <code>Super + Ctrl + Shift + 1…0</code> | 将窗口加入或移出指定标签，可让一个窗口属于多个标签 |
| <code>Super + Tab</code> | 返回上次标签组合 |
| <code>Super + PageUp/PageDown</code> 或 <code>I/U</code> | 前后切换标签；加 <code>Ctrl</code> 的 Page 键移动窗口 |
| <code>Super + Alt + S/T/C/M/G/D</code> | 直接选择滚动 / 主从 / 居中主从 / 单窗 / 网格 / 螺旋布局 |
| <code>Super + R</code> / <code>Super + Shift + R</code> | 下一档 / 上一档滚动列宽 |
| <code>Super + F</code>、<code>Super + ,/.</code> | 整屏列宽 / 向左或右堆叠滚动窗口 |
| <code>Super + Return</code> | 将当前窗口提升为主窗口 |
| <code>Super + -/=</code> / 加 <code>Shift</code> | 调整主区域比例 / 主窗口数量 |
| <code>Super + Shift + G</code> | 切换窗口间隙与圆角 |
| <code>Super + O</code>、<code>Super + Shift + O</code> | 总览 / 字母标签跳转窗口 |
| <code>Super + S</code> / 加 <code>Shift</code> / 加 <code>Ctrl</code> | 切换特殊工作区 / 移入并跟随 / 静默移入 |
| <code>Super + `</code> | 启动或显隐独立的 Kitty 暂存终端 |
| <code>Super + Ctrl + Shift + R</code> | 重载配置 |
| <code>Super + /</code> | 中英双语快捷键速查表 |

截图继续使用 <code>Super + P</code>、<code>Super + Ctrl + P</code>、<code>Super + Alt + P</code> 与 <code>Print</code>。Mango 后端通过原生 IPC 获取窗口和焦点显示器；选区时可单击窗口，<code>screenshot window</code> 仅选窗口。滚动窗口越出显示器的部分会裁掉，隐藏标签页和最小化窗口不会进入选窗列表，取消选择不会截图。

<code>Super + 鼠标左/右键</code> 移动/缩放窗口，<code>Super + 滚轮</code> 跳过空标签；触控板自然滚动、轻触点击和打字禁用保持一致。三指左右滑动切换非空标签，四指上/下滑动打开/关闭总览。媒体键、麦克风静音与亮度键可在锁屏时使用。

显示器默认首选模式、2 倍缩放。使用 <code>wlr-randr</code> 查询或临时调整输出；持久设置写入可写的 <code>~/.config/mango/monitors.conf</code>，例如 <code>monitor_rule=name:^DP-2$,scale:1.5</code>，随后重载。该文件先于默认规则读取，优先匹配；nwg-displays 继续用于 Hyprland/niri。

### Umbriel 快捷键与特性

使用锁定的 nixpkgs 中的 Umbriel 1.1.0（以及配套的 <code>xdg-desktop-portal-umbriel</code>），无需额外 Flake 输入。在 Noctalia Greeter 选择 **Umbriel** 登录。Umbriel 通过自带的 <code>umbriel.service</code> 与 <code>umbriel-session.target</code> 管理 <code>graphical-session.target</code>，自动拉起 Noctalia、Fcitx5、认证代理和桌面门户，并支持 TOML 配置热重载。

Noctalia 的 <code>umbriel</code> 内置模板默认开启。<code>home/umbriel.toml</code> 将 <code>noctalia.toml</code> 置于 <code>[include.optional]</code> 末尾且不在主配置中硬编码颜色表，Noctalia 的应用钩子可直接识别并保持受管理主配置只读；撤销钩子仅清空可写的 <code>~/.config/umbriel/noctalia.toml</code>。外观沿用 10px 圆角、2px 边框、4 次模糊（浮动窗口启用实时底层模糊 <code>blur_optimized = false</code>，平铺窗口与总览保持壁纸缓存优化）、Kitty/Dolphin/Luciole 透明玻璃效果、Noctalia 透明栏去模糊规则，并仅在 <code>stacking</code> 布局中自动显示服务端标题栏（按钮保持圆形，不受 <code>Super + Shift + G</code> 归零圆角影响）；配套的 <code>umbriel-stacking-focus.service</code> 会在聚焦工作区处于 <code>stacking</code> 布局时自动将 <code>input.focus.follows_mouse</code> 切为 <code>"off"</code>（点击激活并置顶），切回平铺布局时恢复 <code>"sloppy"</code>；<code>Super + Shift + G</code>（<code>toggle-gaps</code>）重载后会自动恢复当前工作区的运行时布局。

常用快捷键与 Hyprland 和 niri 保持一致。Umbriel 还支持四种工作区布局、双总览、标签组、命名暂存区、窗口内全屏、浮动窗口最小化和屏幕缩放。

| 快捷键 | 动作 |
| --- | --- |
| <code>Super + T/E/C/B</code>、<code>Super + A/V</code>、<code>Super + Shift + A</code> | Kitty/Luciole/VS Code/Firefox、启动器/剪贴板/控制中心；<code>Super + Shift + T</code> 直接以浮动打开终端；<code>Super + Shift + D</code> 打开 Umbriel 显示器设置面板 |
| <code>Super + Q</code> / <code>Alt + F4</code>、<code>Super + Alt + F4</code> | 关闭窗口 / 强制终止客户端 |
| <code>Super + W</code>、<code>Super + Shift + V</code>、<code>Super + Ctrl + W</code> | 切换浮动 / 在浮动与平铺间切换焦点 / 切换窗口置顶 |
| <code>Super + F</code>、<code>Super + M</code>、<code>Super + Shift + F</code> / <code>Super + F11</code> | 最大化列或平铺块 / 最大化到可用边缘 / 全屏 |
| <code>Super + Alt + F</code> | 窗口内全屏（Umbriel 特性：视频或浏览器全屏留在当前格内） |
| <code>Super + N</code> / <code>Super + Shift + N</code>、<code>Super + Ctrl + D</code> | 最小化/恢复浮动窗口、切换显示桌面（Umbriel 特性） |
| <code>Super + Alt + L</code>、<code>Super + Shift + E</code> | Noctalia 锁屏 / 退出 Umbriel（带确认） |
| <code>Alt + Tab</code>、<code>Super + Tab</code>、<code>Super + Alt + Tab</code> | Noctalia 窗口切换器 / 返回上次工作区 / 返回上次窗口 |
| <code>Super + 方向键</code> 或 <code>H/J/K/L</code> | 方向焦点（兼容浮动窗口）；<code>Super + Ctrl</code> 移动平铺列/窗口或按 50px 步进移动浮动窗口；<code>Super + Shift + 方向键</code> 调整主/次尺寸 |
| <code>Super + Shift + H/J/K/L</code>、<code>Super + Ctrl + Shift + 方向键/HJKL</code> | 切换显示器 / 将列移到对应显示器 |
| <code>Super + 1…0</code> / 加 <code>Shift</code> | 切换动态工作区 1–10 / 移动列到工作区 |
| <code>Super + PageUp/PageDown</code> 或 <code>I/U</code> | 相邻工作区；加 <code>Ctrl</code> 移动列；加 <code>Shift</code> 重排工作区；<code>Super + 滚轮</code> 同理 |
| <code>Super + O</code>、<code>Super + Shift + O</code> | 工作区总览 / 全工作区窗口平铺展开总览（Spread Overview） |
| <code>Super + \</code>、<code>Super + Shift + \</code> | 切换列标签组 / 隐藏或显示标签栏 |
| <code>Super + Alt + Left/Right</code> / 加 <code>Shift</code> | 切换标签页 / 重排标签页顺序 |
| <code>Super + [/]</code>、<code>Super + ,/.</code> | 向左或右并入/弹出列、从左或右拉入窗口 |
| <code>Super + R</code> / 加 <code>Shift</code> / 加 <code>Ctrl</code>、<code>Super + -/=</code> / 加 <code>Shift</code> | 预设列宽正反循环 / 次轴预设循环、±10% 调整主/次轴尺寸 |
| <code>Super + Home/End</code>、<code>Super + G</code> / <code>Ctrl + G</code> / <code>Shift + G</code>、<code>Super + 鼠标中键</code> | 首/末列（加 <code>Ctrl</code> 移动）、列居中 / 浮动窗居中 / 切换窗口间隙与圆角、按住拖曳平移滚动条带 |
| <code>Super + Space</code>、<code>Super + Alt + Space</code>、<code>Super + Alt + S/D/M/K</code> | 循环切换 / 打开 Umbriel Companion 布局面板 / 直达滚动、Dwindle、主从、堆叠布局（按工作区生效） |
| <code>Super + Alt + J</code>、<code>Super + Ctrl + =/-</code> | 切换 Dwindle 分割方向 / 增减 Master 主窗数量 |
| <code>Super + S</code> / 加 <code>Shift</code> / 加 <code>Ctrl</code>、<code>Super + `</code> | 显隐通用暂存区 / 移入或移出 / 单窗轮换；反引号唤出自动启动的 Kitty 暂存终端 |
| <code>Super + Alt + =/-/0</code>、<code>Super + Alt + 滚轮</code> | 指针跟随屏幕放大 / 缩小 / 重置（与 Hyprland 习惯一致） |
| <code>Super + P</code> / <code>Ctrl+P</code> / <code>Alt+P</code> / <code>Print</code>、<code>Super + Shift + P</code> | 共用 <code>screenshot</code> 脚本截图（选区兼选窗 / 冻结选区 / 当前屏 / 全屏）与取色 |
| <code>Super + /</code> / <code>Super + Shift + /</code>、<code>Super + Ctrl + Shift + R</code> | Noctalia <code>soul/umbriel-keybinds</code> 中英双语分组快捷键面板 / 手动重载配置 |

内置着色器池由 <code>home/umbriel.nix</code> 生成至 <code>~/.config/umbriel/effects.toml</code>，默认不启用全局特效。<code>Super + 鼠标左/右键</code> 拖动与缩放以及平铺边缘拖动缩放均由 Umbriel 原生提供；三指滑动用于切换工作区或滚动条带，四指上/下滑分别打开窗口展开总览与工作区总览。显示器配置由 Noctalia 的 [Umbriel Displays](https://noctalia.dev/plugins/community/umbriel-displays)（<code>prponkshe/umbriel-displays</code>）插件图形化管理并持久化写入 <code>~/.config/umbriel/outputs.toml</code>（支持分辨率、刷新率、缩放、拖拽排列、HDR/VRR 与防黑屏守护），也可临时使用 <code>wlr-randr</code>。

### 运行时生成的配置

- Noctalia 写入 <code>~/.config/niri/noctalia.kdl</code>、<code>~/.config/mango/noctalia.conf</code> 和 <code>~/.config/umbriel/noctalia.toml</code>。
- nwg-displays 写入 <code>~/.config/niri/monitor.kdl</code>，以及 Hyprland 的 monitor/workspace Lua 模块；Hyprland 的 <code>Super + Shift + G</code> 将间隙/圆角状态持久化至 <code>~/.config/hypr/gaps.lua</code>。
- Home Manager 首次激活时会创建 niri 的可写 include 文件（<code>noctalia.kdl</code>、<code>monitor.kdl</code>、<code>gaps.kdl</code>），主 <code>config.kdl</code> 仍由声明式配置管理。
- Mango 首次激活时创建可写的 <code>noctalia.conf</code>、<code>monitors.conf</code> 和 <code>gaps.conf</code>，主 <code>config.conf</code> 由 Home Manager 管理。
- Umbriel 首次激活时创建可写的 <code>noctalia.toml</code>、<code>outputs.toml</code> 和 <code>gaps.toml</code>，主 <code>config.toml</code> 与 <code>effects.toml</code> 由 Home Manager 管理。
- 雾凇拼音通过 nixpkgs 的 `rime-ice` 数据包接入 `fcitx5-rime`；用户词库与编译产物保存在用户目录。
- sops-nix 运行时使用主机 SSH Ed25519 密钥作为 Age 密钥来源；<code>.sops.yaml</code> 为 <code>secrets/*.yaml</code> 声明 GPG 与 Age 接收者，但仓库当前没有具体 secret 文件。
- <code>/var/lib/sbctl</code> 保存本机 Secure Boot 私钥，必须纳入安全离线备份，但不能提交到仓库。

### 许可证

MIT
