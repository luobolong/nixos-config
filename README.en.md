# NixOS Configuration

Personal NixOS and Home Manager configuration for an AMD x86-64 workstation and a Lenovo IdeaPad Pro 5 14APH8 laptop.

[中文](README.md)

---

## English

### Overview

This repository is a complete personal machine configuration, not a hardware-neutral module library. It manages NixOS, Home Manager, the boot chain, storage mounts, desktop sessions, development tools, and daily applications.

| Item | Current value |
|---|---|
| Architecture | <code>x86_64-linux</code> |
| Flake outputs | <code>nixosConfigurations.desktop</code>, <code>nixosConfigurations.laptop</code> |
| Host name | <code>nixos</code> (shared by both hosts) |
| User | <code>ben</code> |
| Nixpkgs | <code>nixos-unstable</code> |
| NixOS / Home Manager state version | <code>25.11</code> |
| Time zone | <code>Asia/Taipei</code> |
| Desktop sessions | Hyprland, niri, Mango, and Umbriel |
| Login manager | greetd + Noctalia Greeter |
| System filesystem | Btrfs with zstd compression and Snapper |
| Boot chain | Limine with Secure Boot |

Highlights:

- A single Flake composes NixOS, Home Manager, Limine, sops-nix, and Noctalia.
- Hyprland dynamic tiling, niri scrollable tiling, Mango layouts with tags, and Umbriel multi-layout sessions are available.
- Noctalia provides the bar, launcher, clipboard, notifications, wallpaper, and session UI.
- Fcitx5 with Rime Ice provides Chinese and English input.
- PipeWire, NetworkManager, BlueZ/Blueman, UDisks2, and desktop portals are configured.
- Btrfs subvolumes and periodic TRIM are enabled; Snapper is available for users to manage snapshots and cleanup manually.
- ChatGPT, DeepSeek Harness, and the OBS Bilibili plugin come from nixpkgs; AudioMonitor and bili-danmaku-tui use upstream flakes. [linuxqq-wayland-fix](https://github.com/SHORiN-KiWATA/linuxqq-wayland-fix) provides QQ clipboard, screen-sharing, and screenshot fixes on Wayland.
- Noctalia templates coordinate desktop, GTK3/GTK4, Kitty, and Qt/KDE palettes while retaining Papirus Dark icons and Bibata cursors.

### Multi-host model

The repository maintains both the desktop and laptop Flake outputs on <code>master</code> (the legacy <code>laptop</code> branch has been merged in and is kept only as a historical reference). Both hosts share one <code>flake.lock</code>, <code>modules/</code>, and most of <code>home/</code>. The system host name (<code>networking.hostName</code>) stays <code>nixos</code> on both machines; build targets are selected through the Flake output names <code>desktop</code> and <code>laptop</code>.

| Scope | <code>desktop</code> | <code>laptop</code> |
|---|---|---|
| Intended target | Disko-based AMD x86-64 desktop | Installed Lenovo IdeaPad Pro 5 14APH8 |
| Disk management | Imports Disko and installs the <code>disko</code> package only on <code>desktop</code> | Does not import Disko; only mounts existing filesystems |
| Disk layout | Repartitions <code>/dev/disk/by-id/CHANGE_ME</code> into a 2 GiB ESP and a Btrfs system partition, then creates a separate <code>@root/swap</code> subvolume; NixOS automatically creates a 64 GiB swapfile | Expects existing 2 GiB <code>NIXBOOT</code> and <code>nixos</code> labels; creates no partitions, and NixOS automatically creates a 32 GiB swapfile |
| Btrfs subvolumes | Disko creates <code>@root</code>, <code>@nix</code>, <code>@home</code>, and snapshot subvolumes | Mounts existing <code>@root</code>, <code>@nix</code>, and <code>@home</code>; the initialization service creates a separate <code>@root/swap</code> subvolume if missing |
| Windows dual boot | Uses Windows ESP PARTUUID <code>991a77db-c316-4f75-b9df-bc05e179a798</code>; the ESP should be on another disk that Disko will not erase | Uses <code>084dbc6c-e077-48f9-b6d5-ccd76d8f1d42</code> for the Windows ESP on the same SSD |
| Secondary display service | Enables the <code>turing-screen</code> module and service | Omits <code>turing-screen</code> |
| Internal panel | No EDID override | Loads a corrected EDID in the initrd for the 2880×1800 panel 120 Hz mode |
| Hyprland input | <code>sensitivity = -0.25</code>, <code>scroll_factor = 0.5</code> | <code>sensitivity = 0.3</code>, <code>scroll_factor = 0.3</code> |
| Default Noctalia bar | Session-specific layouts with month, day, and time | Compact session layouts with network, Bluetooth, battery, and a time-only clock |

### Repository layout

~~~text
.
├── .sops.yaml                        # GPG and Age recipient rules
├── flake.nix                         # Inputs, host output, checks, formatter
├── flake.lock
├── hosts/
│   ├── desktop/
│   │   ├── default.nix               # Desktop imports, disko, turing-screen, Home Manager
│   │   ├── disk-config.nix           # Disko layout
│   │   └── hardware-configuration.nix # Desktop AMD hardware, 64 GiB swapfile, ESP
│   └── laptop/
│       ├── default.nix               # Laptop imports and Home Manager wiring
│       ├── disk-config.nix           # Existing partition mounts
│       ├── hardware-configuration.nix # Laptop AMD hardware, 32 GiB swapfile, ESP, EDID
│       └── lenovo-14aph8-edid.hex    # Corrected EDID for the laptop panel
├── modules/
│   ├── core.nix                      # Users, Nix, kernel, SSH, system tools
│   ├── desktop.nix                   # Wayland sessions, audio, Bluetooth, IME, fonts
│   ├── limine.nix                    # Limine dual boot and Secure Boot
│   ├── patches/                     # Limine installer patch
│   ├── snapper.nix                   # Root/home configs; automatic snapshots and cleanup disabled
│   ├── clash-verge.nix               # Clash Verge Rev client and background service
│   ├── mihomo.nix                    # Mihomo service, TUN, and MetaCubeXD
│   ├── secrets.nix                   # sops-nix Age key source
│   └── fonts.conf                    # Fontconfig font priorities
├── home/
│   ├── default.nix                   # Home Manager, applications, theming, services
│   ├── hyprland.lua                  # Hyprland Lua configuration
│   ├── niri.kdl                      # niri configuration
│   ├── mango.nix                     # Mango config and writable includes
│   ├── mango.conf                    # Mango appearance, tags, layouts, and bindings
│   ├── umbriel.nix                   # Umbriel config, shader pools, stacking focus service, and includes
│   ├── umbriel.toml                  # Umbriel appearance, layouts, scratchpads, and bindings
│   ├── noctalia.nix                   # Session-specific bars, plugins, and widget settings
│   ├── noctalia-templates.nix         # Desktop and application template defaults
│   ├── noctalia-app-themes.nix        # GTK, Kitty, Qt/KDE consumers and first-login setup
│   ├── templates/                    # First-login fallback palette
│   ├── scripts/                      # Capture, niri, Umbriel, and Zsh/Lua scripts
│   └── zsh.nix                       # Zsh, Starship, fzf, terminal tools
└── packages/
    ├── default.nix                   # Upstream flakes for packages absent from nixpkgs
    └── patches/                      # Required screenshot interaction patch
~~~

Scripts shorter than 10 lines stay inline in their configuration or calling script; longer scripts live in each directory’s <code>scripts/</code> folder.

### Pre-install customization

#### Host name and user name

Change these values in <code>flake.nix</code>:

~~~nix
let
  system = "x86_64-linux";
  hostname = "nixos";
  username = "ben";
in
~~~

- <code>hostname</code> controls <code>networking.hostName</code> (kept as <code>nixos</code> on both machines), while the Flake outputs are <code>desktop</code> and <code>laptop</code>. Select the target with <code>.#desktop</code> or <code>.#laptop</code>.
- <code>hosts/desktop</code> and <code>hosts/laptop</code> are the host source directories; they do not change automatically with the host name.
- <code>username</code> is passed to the NixOS user and Home Manager configuration. After changing it, review the Git name, email, signing key, and other personal settings in <code>home/default.nix</code>.
- Replace <code>ben</code>, <code>desktop</code>, and <code>laptop</code> in the command examples in this document as needed.

#### Accounts and passwords

<code>modules/core.nix</code> sets <code>users.mutableUsers = false</code>. root and the normal user share the <code>loginPasswordHash</code> variable. The repository currently contains the hash for the weak password <code>q</code>, which is only a placeholder. Generate a new hash and replace it before installation:

~~~bash
nix shell nixpkgs#mkpasswd -c mkpasswd -m sha-512
~~~

Split this into two hash variables if root and the normal user should have different passwords. OpenSSH is enabled while the firewall is disabled, so also adjust <code>services.openssh</code>, authentication, and <code>networking.firewall</code> for the target network.

#### CPU, graphics, and laptop panel

<code>hosts/desktop/hardware-configuration.nix</code> and <code>hosts/laptop/hardware-configuration.nix</code> assume an AMD CPU and AMDGPU. They enable <code>kvm-amd</code>, AMD microcode, early AMDGPU KMS, and 32-bit graphics support. Intel, NVIDIA, or other hardware needs corresponding changes.

The <code>laptop</code> target additionally loads a corrected EDID for the Lenovo IdeaPad Pro 5 14APH8. Only the matching 2880×1800 panel needs these settings. On another device, remove the EDID firmware build, the <code>drm.edid_firmware</code> kernel parameter, and the related firmware path.

#### Windows ESP

Limine locates Windows Boot Manager through the GPT PARTUUID of the Windows ESP. Find the actual value and update <code>boot.loader.limine.windowsEfiPartuuid</code> in the corresponding host's <code>hardware-configuration.nix</code>:

~~~bash
lsblk -o PATH,SIZE,FSTYPE,LABEL,PARTUUID,PARTLABEL,MOUNTPOINTS
~~~

This is the partition PARTUUID, not the filesystem UUID. Back up the BitLocker recovery key and important data before installation. For dual-boot machines, disable Windows Fast Startup and suspend BitLocker before repartitioning or changing boot keys.

### Required pre-deployment review

Do not deploy this repository unchanged without checking all of the following:

1. Replace the default password hash and review the host name, user name, Git identity, and sops recipients.
2. OpenSSH is enabled while the firewall is disabled; the network and SSH authentication policy must make this acceptable.
3. The <code>desktop</code> Disko device is no longer <code>/dev/disk/by-id/CHANGE_ME</code>, and the selected disk is definitely safe to erase in full.
4. The labels and root, nix, and home subvolumes expected by <code>laptop</code> already exist; the initialization service only creates the missing <code>/swap</code> subvolume and needs enough disk space for a 32 GiB swapfile.
5. The Windows ESP PARTUUID matches the current machine, and the Windows ESP is not the Disko target.
6. The <code>laptop</code> EDID override is only enabled on the matching Lenovo panel.
7. Limine installs to the NixOS ESP and registers a UEFI boot entry.
8. A bootable installer, full backup, and any necessary firmware or BitLocker recovery method are ready.

### Select and validate a target

~~~bash
git clone https://github.com/luobolong/nixos-config.git
cd nixos-config

nix flake check
nix build .#nixosConfigurations.desktop.config.system.build.toplevel --no-link
# or
nix build .#nixosConfigurations.laptop.config.system.build.toplevel --no-link
~~~

Flakes only see files tracked by Git or added to its index. After creating a local configuration file, explicitly run <code>git add FILE_PATH</code> before validation.

### Installation

The following procedures assume that the installer was booted in UEFI mode. Connect to the network and confirm the environment first:

~~~bash
sudo systemctl start NetworkManager
nmtui
test -d /sys/firmware/efi && echo UEFI || echo "Not booted in UEFI mode"
~~~

#### desktop: install a fresh disk with Disko

> **Warning:** this procedure destroys the entire disk referenced by <code>hosts/desktop/disk-config.nix</code>. It cannot preserve an existing Windows installation on that disk. The current <code>desktop</code> setup assumes that the Windows ESP is on another disk that Disko will not touch.

1. Inspect stable device paths and repeatedly verify the target by capacity, model, and serial number:

   ~~~bash
   ls -l /dev/disk/by-id/
   lsblk -o PATH,SIZE,MODEL,SERIAL,FSTYPE,LABEL,PARTUUID,MOUNTPOINTS
   ~~~

2. Replace <code>/dev/disk/by-id/CHANGE_ME</code> in <code>hosts/desktop/disk-config.nix</code> with the complete, verified by-id path. The default layout is a 2 GiB ESP and a Btrfs partition using the remaining space; a separate <code>@root/swap</code> subvolume lives at <code>/swap</code>, and NixOS automatically creates the 64 GiB <code>/swap/swapfile</code> on first boot or configuration switch.

3. Review the configuration again, then run Disko in destroy, format, and mount mode:

   ~~~bash
   nix flake check
   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- \
     --mode destroy,format,mount ./hosts/desktop/disk-config.nix
   findmnt -R /mnt
   ~~~

4. Confirm that <code>/mnt</code>, <code>/mnt/nix</code>, <code>/mnt/home</code>, and <code>/mnt/boot</code> all come from the target disk, then install:

   ~~~bash
   sudo nixos-install --flake .#desktop --no-root-passwd
   sudo reboot
   ~~~

The upstream quickstart also states that this procedure wipes the disk and does not support a dual-boot layout. Read the [Disko Quickstart](https://github.com/nix-community/disko/blob/master/docs/quickstart.md) before running it.

To migrate an existing <code>desktop</code> installation from a swap partition, run <code>sudo nixos-rebuild switch --flake .#desktop</code> to create the swap subvolume and file. This does not require rerunning Disko or deleting the old partition. The separate swap subvolume is excluded from Snapper root snapshots. After rebooting into the new configuration, systemd records the hibernation device and file offset automatically through the UEFI <code>HibernateLocation</code> variable, without a hardcoded <code>resume_offset</code>.

See the [swapfile and hibernation guide (Chinese)](docs/swapfile-hibernation.md) for the <code>desktop</code> host's migration, resume verification, explicit-offset fallback, and rollback steps, including Secure Boot / lockdown checks and the old partition's disk space.

#### laptop: install manually in free space beside Windows

This target does not run Disko. It assumes that Windows already uses UEFI/GPT and that only the following new partitions are created in previously unallocated space:

| Partition | Size | Format/label | Purpose |
|---|---:|---|---|
| NixOS ESP | 2 GiB | FAT32, <code>NIXBOOT</code> | <code>/boot</code> and Limine boot files |
| System | Remaining space | Btrfs, <code>nixos</code> | root, nix, and home subvolumes |

Swap and hibernation use a 32 GiB <code>/swap/swapfile</code> in a separate <code>/swap</code> subvolume. NixOS creates it on first boot or configuration switch; no dedicated swap partition is needed.

1. Identify the target disk and create two new partitions only in the unallocated space released by Windows. Do not format the Windows ESP, MSR, system, or recovery partitions:

   ~~~bash
   ls -l /dev/disk/by-id/
   lsblk -o PATH,SIZE,MODEL,FSTYPE,LABEL,PARTUUID,PARTLABEL,MOUNTPOINTS
   sudo cfdisk /dev/disk/by-id/DEVICE
   ~~~

2. Format only the two newly created partitions, replacing the sample device names with their actual paths:

   ~~~bash
   sudo mkfs.fat -F 32 -n NIXBOOT /dev/NEW_ESP
   sudo mkfs.btrfs -f -L nixos /dev/NEW_BTRFS
   ~~~

3. Create the Btrfs subvolumes required by the configuration:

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

4. Mount the system exactly as declared:

   ~~~bash
   sudo mount -o subvol=@root,compress=zstd,noatime /dev/disk/by-label/nixos /mnt
   sudo mkdir -p /mnt/nix /mnt/home /mnt/boot
   sudo mount -o subvol=@nix,compress=zstd,noatime /dev/disk/by-label/nixos /mnt/nix
   sudo mount -o subvol=@home,compress=zstd,noatime /dev/disk/by-label/nixos /mnt/home
   sudo mount -o umask=0077 /dev/disk/by-label/NIXBOOT /mnt/boot
   findmnt -R /mnt
   ~~~

5. Temporarily mount the existing Windows ESP and verify its boot file and PARTUUID. Do not format it:

   ~~~bash
   sudo mkdir -p /mnt/windows-esp
   sudo mount /dev/WINDOWS_ESP /mnt/windows-esp
   test -f /mnt/windows-esp/EFI/Microsoft/Boot/bootmgfw.efi
   lsblk -no PARTUUID /dev/WINDOWS_ESP
   sudo umount /mnt/windows-esp
   ~~~

6. Put that PARTUUID in <code>hosts/laptop/hardware-configuration.nix</code>. After verifying the labels and subvolumes, install:

   ~~~bash
   ls -l /dev/disk/by-label/NIXBOOT
   ls -l /dev/disk/by-label/nixos
   sudo btrfs subvolume list /mnt
   sudo nixos-install --flake .#laptop --no-root-passwd
   sudo reboot
   ~~~

For existing laptop installations, the new configuration stops managing the old swap partition. See the [laptop swapfile migration notes (Chinese)](docs/swapfile-hibernation.md#laptop-swapfile) for verification and hibernation steps. Switching configurations does not delete the old partition or expand Btrfs.

On a fresh install whose firmware does not yet trust the local signing keys, leave Secure Boot off until you enroll them. A machine that already trusts those keys can keep its Secure Boot settings.

### Apply the configuration

On an already running NixOS target:

~~~bash
sudo nixos-rebuild switch --flake .#desktop
# or
sudo nixos-rebuild switch --flake .#laptop
~~~

To prepare the next boot without switching the running system:

~~~bash
sudo nixos-rebuild boot --flake .#desktop
# or
sudo nixos-rebuild boot --flake .#laptop
~~~

Limine enables <code>remember_last_entry</code> so it selects the last booted entry by default, falling back to <code>NixOS</code> when no valid remembered entry exists. Expand <code>NixOS (All generations)</code> to select a retained generation. <code>Windows Boot Manager</code> starts Windows from its own EFI partition.

### Secure Boot

The Limine installer uses the keys in <code>/var/lib/sbctl</code> to sign its EFI executable, which contains the hash of its boot configuration. An existing installation can reuse the same keys already trusted by firmware. To prepare the migration for the next boot, run <code>sudo nixos-rebuild boot --flake .#desktop</code> (or <code>.#laptop</code>). Check the signature and firmware boot order:

~~~bash
sudo sbctl verify
sudo efibootmgr -v
~~~

Verify that the current NixOS generation, a previous generation, and Windows all boot from Limine before removing the old loader files and firmware entries.

On a fresh installation, Limine creates missing sbctl keys during installation. Firmware enrollment is manual. Keep the BitLocker recovery key available, enroll the local keys in firmware Setup Mode using <code>sudo sbctl enroll-keys --microsoft</code> to retain the Microsoft certificates, then enable Secure Boot. Keep the private keys in <code>/var/lib/sbctl</code> out of the repository.

### First-login checks

After entering the graphical session for the first time:

- Start Hyprland, niri, Mango, and Umbriel once from Noctalia Greeter and verify login, locking, logout, and login again.
- Run <code>hyprctl monitors</code>, <code>niri msg outputs</code>, <code>mmsg get all-monitors</code>, or <code>umbriel outputs</code> in the corresponding session. On <code>laptop</code>, confirm that the internal display offers 2880×1800 at 120 Hz.
- Inspect EDID and AMDGPU messages with <code>journalctl -b -k | grep -Ei 'edid|displayid|amdgpu'</code>.
- Toggle Fcitx5/Rime with <code>Ctrl + Space</code> and select the Rime Ice schema with <code>F4</code>. If the candidate window fails, run <code>fcitx5 -r</code> and <code>fcitx5-configtool</code>.
- Check <code>systemctl --user --failed</code> and <code>systemctl --user status noctalia</code>, and make sure Noctalia and other user services did not fail.
- Fully quit QQ, including its tray icon, then launch “QQ (Wayland Fix)” and check clipboard access, screen sharing, and screenshots. Run <code>linuxqq-wayland-fix --doctor</code> for diagnostics.
- Before first use of Claude Code or Codex, add and enable the corresponding API provider in CC Switch. This configuration does not store those service tokens.
- Gemini CLI has been replaced with Antigravity CLI. Run <code>agy</code> and follow the first-launch prompts to sign in with your Google account and import the legacy Gemini configuration you need.
- Launch the Antigravity desktop app from the application menu or run <code>antigravity</code> in a terminal.
- Run <code>nvim</code> once so AstroNvim can complete plugin initialization.
- Recheck <code>sudo sbctl status</code>, the Windows boot entry, audio, Bluetooth, suspend, and resume.

### Routine maintenance

~~~bash
# Format Nix files
nix fmt

# Run the full Flake check
nix flake check

# Build only the Home Manager generation (desktop shown; use laptop for the laptop)
nix build .#nixosConfigurations.desktop.config.home-manager.users.ben.home.activationPackage --no-link

# Update nixpkgs and upstream flakes together; review flake.lock before committing
nix flake update
sudo nixos-rebuild switch --flake .#desktop
# or on the laptop:
# sudo nixos-rebuild switch --flake .#laptop

# Compare system closures
nix build .#nixosConfigurations.desktop.config.system.build.toplevel
nvd diff /run/current-system result
~~~

Package sources follow **nixpkgs → upstream project flake → necessary local fixes**. ChatGPT, Codex, Claude Code, DeepSeek Harness, Noctalia, Rime Ice, and the OBS Bilibili plugin share the system nixpkgs lock. AudioMonitor, bili-danmaku-tui, Turing Screen, and the QQ Wayland fix use upstream flakes whose nixpkgs inputs follow the system. Updates use `nix flake update`; separate installers, duplicate package definitions, and application-specific update scripts have been removed. The session PATH checks the Nix user profile before `~/.local/bin`, so older standalone installs do not take precedence.

Codex and ChatGPT's Tectonic helper already declare the system libraries they need in the pinned nixpkgs, and the official cache serves their builds, so they are no longer overridden and are substituted as binaries. CC Switch 3.16.5 still omits the system SQLite that rusqlite links against, so its build fails with `cannot find -lsqlite3` and nothing is cached; `modules/core.nix` keeps that single dependency fix, which can be dropped once nixpkgs adds it. AudioMonitor needs a small installation fix because its upstream flake calls a removed icon generator. The screenshot drag threshold, Noctalia hooks for read-only configurations, and Mango session and portal integration still support existing behavior and remain necessary. Spotify and the ChatGPT desktop app are Electron applications; because `NIXOS_OZONE_WL` only reaches login shells here, both launchers pass the Wayland ozone flags explicitly so they do not fall back to XWayland.

Automatic Nix garbage collection is disabled; the system still optimizes the store weekly. Snapper's <code>root</code> (<code>/</code>) and <code>home</code> (<code>/home</code>) configurations are defined in <code>modules/snapper.nix</code>, with automatic snapshot creation and all automatic cleanup algorithms disabled and no snapshot retention limits configured. Timeline and cleanup timers do not start at boot; boot snapshots and automatic backup tasks are also not enabled. Users create and delete snapshots manually through Btrfs Assistant or Snapper. Replace the host and user attribute names above after changing either value.

### Data and backups

root and Home use separate persistent Btrfs subvolumes, and <code>XDG_PROJECTS_DIR</code> points to <code>~/Workspace</code>. Inspect space and snapshots with:

~~~bash
sudo btrfs filesystem usage /
snapper list-configs
snapper -c root list
snapper -c home list
systemctl list-timers 'snapper-*'
~~~

Nix generates the <code>root</code>/<code>home</code> configurations and configuration list; edit <code>modules/snapper.nix</code> and rebuild the system to change their settings. Use Btrfs Assistant or Snapper to create, inspect, and delete snapshots manually.

Snapper snapshots are useful for local rollback, but they are not an off-machine backup. Back up user data, uncommitted local configuration, the Secure Boot keys under <code>/var/lib/sbctl</code>, and the host SSH Ed25519 private key used to decrypt sops secrets. None of these private keys should enter a public repository.

### Desktop and user environment

| Area | Configuration |
|---|---|
| Sessions | Noctalia Greeter offers Hyprland, niri, Mango, and Umbriel; Mango and Umbriel manage the graphical-session lifecycle natively |
| Shell | Zsh vi mode, shared history, fzf, zoxide, eza, bat, lf |
| Prompt | Starship with OS, directory, Git state, and language versions |
| Terminal | Kitty, JetBrains Mono Nerd Font, Noctalia palette, 90% opacity |
| File manager | Luciole (default, with GVfs for trash and remote locations); Dolphin with Fusion, compact toolbar, and right-side information panel remains installed |
| Launcher/bar/notifications | Noctalia with JetBrains Mono Nerd Font for the bar; Mako and legacy network/Bluetooth tray autostart are disabled |
| Input method | Fcitx5 + Rime Ice with a horizontal list of seven candidates per page |
| Theme | Noctalia palettes, Papirus Dark, Bibata Modern Ice cursor |
| Editors | AstroNvim with absolute line numbers, VS Code, JetBrains IDEs |
| Defaults | Kitty for terminals, Luciole for directories (including `FileManager1`), Firefox for the web, VS Code for text, Okular for PDF, Gwenview for images, mpv for media, Ark for archives |
| Audio | PipeWire with ALSA, 32-bit ALSA, and PulseAudio compatibility |
| Wayland tools | GTK portal, wlr portal for Mango, Umbriel desktop portal, wl-clipboard, Satty, grim/slurp, nwg-displays, wlr-randr |
| Network proxy | Open Clash Verge Rev from the app menu or run `clash-verge`. The client does not launch at login by default. |

Clash Verge Rev manages its own proxy core through a background service. The following commands are only for running Mihomo and MetaCubeXD separately.

Run `sudo systemctl start mihomo`, then open [MetaCubeXD](http://127.0.0.1:9090/ui/). The HTTP/SOCKS proxy defaults to `127.0.0.1:7890`. On first activation, the system creates a root-only `/etc/mihomo/config.yaml` with direct routing if the file is missing. Use `sudoedit /etc/mihomo/config.yaml` to edit subscriptions, rules, or `tun.enable`, then run `sudo systemctl restart mihomo`. If the configuration sets a `secret`, enter it in the dashboard.

Desktop applications include Firefox, Spotify, QQ, LocalSend, OBS Studio, Cheese, Mission Center, Pavucontrol, AudioMonitor, ChatGPT, Okular, Gwenview, Ark, VS Code, IntelliJ IDEA, DataGrip, and GoLand.

Development and maintenance tools include GCC, CMake, Make, pkg-config, Node.js, Python, OpenJDK 25, Lua language server, nil, nixfmt, ShellCheck, Codex, Claude Code, DeepSeek Harness, sops, nh, nvd, and nix-output-monitor.

Installed font families cover Inter, Source Serif, Noto CJK/Emoji, Sarasa Gothic, Ioskeley Mono (Term Nerd Font), Cousine Nerd Font, and JetBrains Mono Nerd Font.

### Noctalia bars

<code>home/noctalia.nix</code> uses Noctalia's <code>[include]</code> and <code>$XDG_CURRENT_DESKTOP</code> to select one bar at login. Each bar has its own widget order. Widgets with the same ID share settings. Built-in and plugin panels (Control Center, Wallpaper, Session, Video Wallpaper, Umbriel Companion, Umbriel Displays, and Lyrics) default to <code>floating</code> to avoid concave corner flares against the transparent bar; Control Center keeps <code>control_center_position = "auto"</code> with <code>open_near_click_control_center = true</code> (alongside near-click popups for Wallpaper and Video Wallpaper) so bar widget clicks open next to the clicked widget, while <code>Super + Shift + A</code> invokes <code>noctalia-control-center-centered</code> to open it centered; <code>panel_overlap = -2</code> only applies if a panel is switched back to attached.

| Session | Bar name | Start | Center |
|---|---|---|---|
| Umbriel | <code>umbriel</code> | Umbriel Companion, Settings, Wallpaper, Video Wallpaper, Active Window | Unified Taskbar, Umbriel Scratchpad |
| niri | <code>niri</code> | Settings, Wallpaper, Video Wallpaper, Active Window | Unified Taskbar |
| Hyprland, Mango | <code>hyprland</code>, <code>mango</code> | Settings, Wallpaper, Video Wallpaper, Active Window | Workspaces |

Desktop bars end with Tray, Volume, Notifications, Clock, and Session using <code>{:%m/%d %H:%M}</code>; <code>laptop</code> bars use a compact layout ending with Tray, Network, Bluetooth, Volume, Battery, Notifications, Clock, and Session using <code>{:%H:%M}</code>. Bitwarden, Keybind Cheatsheet, Lyrics, Umbriel Displays, and Umbriel Keybinds are also enabled by default. Home Manager installs the <code>bw</code> CLI for Bitwarden. Sign in separately to use it.

Settings saved in Noctalia take precedence. Use Reset on the relevant bar setting to restore the declared default. When upgrading, if <code>~/.local/state/noctalia/settings.toml</code> still has <code>[bar.default]</code> and no <code>[bar.umbriel]</code>, back up the file and rename that section to <code>[bar.umbriel]</code> to avoid a second bar.

### Noctalia application palettes

<code>home/noctalia-app-themes.nix</code> connects GTK3/GTK4, Kitty, Qt, and KDE to Noctalia. Their templates are enabled by default and can be disabled in Noctalia. Existing fonts, sizes, Papirus icons, Kitty's 90% opacity, and Dolphin's compact layout are retained.

- GTK3 installs and selects <code>adw-gtk3-dark</code>. Noctalia's hooks manage the CSS imports for both GTK versions, support independent toggles, and remove imports when disabled while preserving other user styles. GTK4 does not inject a GTK3 base theme.
- Kitty declares <code>include themes/noctalia.conf</code>. A replacement Noctalia apply hook only verifies the include and signals Kitty to reload, avoiding the upstream hook's unconditional <code>touch</code> of the read-only main config. Disabling the template clears the writable palette and reloads Kitty. Compositor undo hooks likewise preserve managed includes and clear only generated colors. The Noctalia binary comes from nixpkgs.
- Qt5/Qt6 use the built-in <code>Fusion</code> style, with qt5ct/qt6ct selecting their respective <code>colors/noctalia.conf</code>. The <code>kcolorscheme</code> template is enabled by default, merges colors into writable <code>kdeglobals</code>, and notifies KDE applications while preserving icons, terminal, and wallet settings.
- Dolphin uses Fusion widgets and a standard background; compositor rules control whole-window opacity. Qt/KDE use Noctalia's built-in templates, without a Kvantum base theme, color conversion script, or custom SVG templates.

Activation seeds only missing Kitty, Qt, and KDE files with a Catppuccin Mocha fallback, so first login has usable themes. Rebuilds preserve existing generated palettes. Noctalia generates GTK colors when applying its templates and subsequently updates the writable files with the selected theme; some Qt applications may need reopening to refresh every widget. See the [Noctalia GTK/Qt documentation](https://docs.noctalia.dev/noctalia/templates/official/gtk-qt/).

### Hyprland key bindings

Hyprland, niri, and Mango use the Noctalia [Keybind Cheatsheet](https://noctalia.dev/plugins/community/keybind-cheatsheet) plugin, toggled with <code>Super + /</code>. Bilingual Chinese/English descriptions and categories live in each compositor configuration; search in either language (for example, “截图” or “screenshot”). The cheatsheet displays bindings; use <code>Super + A</code> to launch applications.

<code>Super + A</code> runs <code>noctalia msg panel-toggle launcher</code> directly.

After editing and reloading the compositor configuration, refresh the cheatsheet cache with:

~~~bash
noctalia msg plugin kenn/keybind-cheatsheet:data all refresh
~~~

#### Windows, focus, and applications

| Binding | Action |
|---|---|
| <code>Super + Q</code> / <code>Alt + F4</code> | Close the active window |
| <code>Super + Alt + F4</code> | Force-kill the active window |
| <code>Super + W</code> | Toggle floating |
| <code>Super + Shift + W</code> | Set floating and toggle pinning |
| <code>Super + Ctrl + W</code> | Toggle pinning for an already floating window |
| <code>Super + G</code> | Toggle window grouping |
| <code>Super + Shift + G</code> | Toggle window gaps and rounding (0 vs default 5/10px gaps, 10px corners) |
| <code>Super + Ctrl + H</code> / <code>Super + [</code> | Select the previous group member |
| <code>Super + Ctrl + L</code> / <code>Super + ]</code> | Select the next group member |
| <code>Super + J</code> | Toggle the Dwindle split direction |
| <code>Super + D</code> / <code>Shift + F11</code> | Toggle fullscreen |
| <code>Super + M</code> | Toggle maximized state |
| <code>Super + Arrow</code> | Move focus in a direction |
| <code>Super + Ctrl + Shift + Arrow</code> | Move the active window |
| <code>Super + Shift + Arrow</code> | Resize in 50 px steps |
| <code>Super + left mouse</code> / <code>Super + Z</code> | Drag a window |
| <code>Super + right mouse</code> / <code>Super + X</code> | Resize a window |
| <code>Alt + Tab</code> | Open the Noctalia window switcher |
| <code>Super + L</code> | Lock with Hyprlock |
| <code>Super + Alt + Z</code> | Toggle pointer-centered zoom between 1× and 2× |
| <code>Super + Alt + =/-</code> | Increase/decrease zoom in 0.25× steps; hold to repeat |
| <code>Super + Alt + 0</code> | Reset zoom to 1× |
| <code>Super + Alt + wheel</code> | Adjust zoom in 0.25× steps |
| <code>Super + T/E/C/B/F</code> | Open Kitty / Luciole / VS Code / Firefox |
| <code>Ctrl + Shift + Escape</code> | Open Mission Center |
| <code>Super + A/V</code>, <code>Super + Shift + A</code> | Open the Noctalia launcher / clipboard / centered Control Center |
| <code>Super + /</code> | Open the Noctalia keybind cheatsheet (Chinese/English search) |

Window group tabs use Noctalia theme background colors, a title font size of 10, and a tab height of 20.

#### Workspaces and gestures

| Binding or gesture | Action |
|---|---|
| <code>Super + 1..9/0</code> | Focus workspace 1..9/10 |
| <code>Super + Shift + 1..9/0</code> | Move the window to a workspace and follow it |
| <code>Super + Ctrl + Down</code> | Focus an empty workspace |
| <code>Super + Ctrl + Left/Right</code> | Focus the previous/next relative workspace |
| <code>Super + Alt + Ctrl + Left/Right</code> | Move the window to a relative workspace and follow |
| <code>Super + external mouse wheel</code> | Move across existing workspaces; excluded for trackpads |
| <code>Super + S</code> | Toggle special workspace S |
| <code>Super + Shift + S</code> | Move to S and follow |
| <code>Super + Alt + S</code> | Move silently to S |
| Three-finger horizontal swipe | Move one workspace at a time; swipe past the last workspace to create an empty one |
| Four-finger swipe | Drag the active window |
| Four-finger pinch in / out | Unset maximized / toggle maximized |

#### Capture

| Binding | Action |
|---|---|
| <code>Super + Shift + P</code> | Pick and copy a color |
| <code>Super + P</code> | Capture a region |
| <code>Super + Ctrl + P</code> | Freeze, then capture a region |
| <code>Super + Alt + P</code> | Capture the focused output |
| <code>Print</code> | Capture all outputs |

Hyprland, niri, Mango, and Umbriel share the <code>screenshot</code> script, which selects the capture backend for the current session. The capture workflow follows [HyDE](https://github.com/HyDE-Project/HyDE/blob/master/Configs/.local/lib/hyde/screenshot.sh): copy the original image to the clipboard, then open Satty for annotation. In Hyprland, clicking a window during area selection also captures that window; pointer movement of up to 5 logical pixels along either axis preserves the window selection, and exceeding that threshold starts a region selection.

In Satty, <code>Enter</code> / <code>Ctrl + C</code> copies the edited image and exits; <code>Ctrl + S</code> saves it to <code>Screenshots</code> under the XDG pictures directory and exits, followed by a save notification. Copying alone does not write a file. Closing the editor without copying leaves the original image in the clipboard.

The script also accepts HyDE's <code>s</code> (area), <code>sf</code> (frozen area), <code>m</code> (focused output), and <code>p</code> (all outputs) modes, for example <code>screenshot sf</code>. Add <code>--no-annotate</code> to copy and save directly, or <code>--no-notify</code> to disable notifications. Existing arguments and bindings remain available.

Volume up, volume down, mute, and brightness keys remain available while locked. Volume and brightness change in 5% steps and repeat while held.

### niri key bindings

#### Windows, directional actions, and monitors

| Binding | Action |
|---|---|
| <code>Super + Q</code> / <code>Alt + F4</code> | Close the focused window |
| <code>Super + W</code> | Toggle floating |
| <code>Super + Shift + V</code> | Switch focus between floating and tiling layers |
| <code>Super + Shift + F</code> / <code>Super + F11</code> | Toggle fullscreen |
| <code>Super + F</code> | Maximize the column |
| <code>Super + M</code> | Maximize the window to available edges |
| <code>Super + Backslash</code> | Toggle tabbed column display |
| <code>Super + Alt + L</code> | Lock through Noctalia |
| <code>Alt + Tab</code> / <code>Alt + Shift + Tab</code> | Cycle forward/backward through niri's native window switcher with live previews |
| <code>Super + Tab</code> | Focus the previous workspace |
| <code>Super + Escape</code> | Toggle shortcut inhibition |
| <code>Super + Shift + E</code> | Exit niri |
| <code>Super + Arrow</code> | Move a floating window by 50 px; otherwise move tiled focus |
| <code>Super + H/J/K/L</code> | Move focus in a direction |
| <code>Super + Ctrl + Arrow</code> / <code>Super + Ctrl + H/J/K/L</code> | Move columns horizontally or windows vertically within a column |
| <code>Super + Shift + Arrow</code> | Resize a floating window by 50 px; otherwise focus a monitor |
| <code>Super + Shift + H/J/K/L</code> | Focus a monitor in a direction |
| <code>Super + Ctrl + Shift + Arrow</code> / <code>H/J/K/L</code> | Move the column to a monitor |

The smart directional helper first inspects the focused window. Floating move and resize operations use the window ID captured by that same query, preventing a focus change between IPC requests from targeting another window.

#### Dynamic workspaces and scrolling layout

| Binding | Action |
|---|---|
| <code>Super + 1..9/0</code> | Focus dynamic index 1..9/10 |
| <code>Super + Shift + 1..9/0</code> | Move the current column to an index |
| <code>Super + PageDown/PageUp</code> / <code>Super + U/I</code> | Focus the next/previous workspace |
| <code>Super + Ctrl + PageDown/PageUp</code> / <code>Super + Ctrl + U/I</code> | Move the column to an adjacent workspace |
| <code>Super + Shift + PageDown/PageUp</code> / <code>Super + Shift + U/I</code> | Reorder the current workspace |
| <code>Super + wheel</code> | Switch workspaces |
| <code>Super + Ctrl + wheel</code> | Move the column to an adjacent workspace |
| <code>Super + O</code> | Toggle overview |
| <code>Super + R</code> / <code>Super + Shift + R</code> | Cycle preset column widths forward/backward |
| <code>Super + Ctrl + R</code> | Reset window height |
| <code>Super + -/=</code> | Adjust column width by 10% |
| <code>Super + Shift + -/=</code> | Adjust window height by 10% |
| <code>Super + [/]</code> | Consume or expel toward the left/right |
| <code>Super + ,/.</code> | Consume the window to the right / expel the bottom window |
| <code>Super + Home/End</code> | Focus the first/last column |
| <code>Super + Ctrl + Home/End</code> | Move the column to the beginning/end |
| <code>Super + G</code> / <code>Super + Ctrl + G</code> / <code>Super + Shift + G</code> | Center the current column / all fully visible columns / toggle window gaps and rounding |
| <code>Super + Ctrl + F</code> | Expand the column into remaining width |
| <code>Super + /</code> | Open the Noctalia keybind cheatsheet (Chinese/English search) |

Application and capture bindings largely match Hyprland: <code>Super + T/E/C/B</code>, <code>Super + A/V</code>, <code>Super + Shift + A</code>, <code>Ctrl + Shift + Escape</code>, and the same <code>P</code>/<code>Print</code> capture family. niri additionally binds microphone mute, Playerctl playback controls, and media/brightness keys that remain available while locked.

### Mango bindings and layouts

Uses Mango 0.18.2 from the locked nixpkgs, without another Flake input. Select **Mango** in Noctalia Greeter. Mango imports its Wayland/IPC environment and starts the shipped <code>mango-session.target</code>, bringing up Noctalia, Fcitx5, the authentication agent, and portals; logout stops the graphical session. See the [official Mango documentation](https://mangowm.github.io/docs/) for configuration syntax.

The built-in template switch, <code>hyprland</code>, <code>niri</code>, <code>mango</code>, and <code>umbriel</code> compositor templates, and <code>gtk3</code>, <code>gtk4</code>, <code>kitty</code>, <code>qt</code>, <code>kcolorscheme</code>, <code>luciole</code>, and <code>btop</code> application templates are enabled by default, selecting only installed applications and compositors. <code>noctalia-templates.nix</code> only supplies defaults; settings saved through the Noctalia UI take precedence and are not reset during startup, rebuilds, or settings changes. Mango explicitly sets <code>auto_reload_config=1</code> and reads the writable <code>~/.config/mango/noctalia.conf</code>, so palette updates reload automatically without Noctalia editing the managed main config. See the [official Noctalia Mango template documentation](https://docs.noctalia.dev/noctalia/templates/official/mango/).

Every tag starts with a half-width scroller layout. Width presets follow niri's thirds, halves, and two-thirds, plus full width. Each tag keeps its own layout; <code>Super + Space</code> cycles scroller, master-stack, centered master, monocle tabs, grid, and dwindle. Appearance follows the existing 10px rounding, 2px borders, 5/10px gaps, Kitty/Dolphin/Luciole transparency, and Noctalia palette.

| Binding | Action |
| --- | --- |
| <code>Super + T/E/C/B</code>, <code>Super + A/V</code>, <code>Super + Shift + A</code> | Kitty/Luciole/VS Code/Firefox, launcher/clipboard/Control Center |
| <code>Super + Q/W/M</code> | Close / float / maximize |
| <code>Super + Shift + F</code> / <code>Super + F11</code> | Fullscreen |
| <code>Super + Alt + L</code>, <code>Super + Shift + E</code> | Noctalia lock / quit Mango |
| <code>Alt + Tab</code> / <code>Alt + Shift + Tab</code> | Native window switcher across monitors |
| <code>Super + arrows</code> or <code>H/J/K/L</code> | Directional focus |
| <code>Super + Ctrl + arrows</code> | Move tiled windows |
| <code>Super + Shift + arrows</code> | Resize windows |
| <code>Super + Shift + H/J/K/L</code> | Focus monitors |
| <code>Super + Ctrl + Shift + arrows</code> | Move windows to monitors |
| <code>Super + 1…0</code> / with <code>Shift</code> | View tags 1–10 / move window and follow |
| <code>Super + Ctrl + 1…0</code> | Add/remove a tag in the current view; view several tags together |
| <code>Super + Ctrl + Shift + 1…0</code> | Add/remove window membership in a tag |
| <code>Super + Tab</code> | Return to the previous tagset |
| <code>Super + PageUp/PageDown</code> or <code>I/U</code> | Previous/next tag; add <code>Ctrl</code> to Page keys to move windows |
| <code>Super + Alt + S/T/C/M/G/D</code> | Scroller / tile / centered master / monocle / grid / dwindle |
| <code>Super + R</code> / <code>Super + Shift + R</code> | Next/previous scroller width preset |
| <code>Super + F</code>, <code>Super + ,/.</code> | Full-width column / stack scroller windows left or right |
| <code>Super + Return</code> | Promote the focused window to master |
| <code>Super + -/=</code> / with <code>Shift</code> | Adjust master ratio / master count |
| <code>Super + Shift + G</code> | Toggle window gaps and rounding |
| <code>Super + O</code>, <code>Super + Shift + O</code> | Overview / jump to a window by letter label |
| <code>Super + S</code> / with <code>Shift</code> / with <code>Ctrl</code> | Toggle special workspace / move and follow / send silently |
| <code>Super + `</code> | Launch or toggle a dedicated Kitty scratch terminal |
| <code>Super + Ctrl + Shift + R</code> | Reload configuration |
| <code>Super + /</code> | Chinese/English keybind cheatsheet |

Capture uses the same <code>Super + P</code>, <code>Super + Ctrl + P</code>, <code>Super + Alt + P</code>, and <code>Print</code> bindings. The Mango backend queries windows and the focused monitor through native IPC. Click a window during area selection, or use <code>screenshot window</code> for window-only selection. Scroller rectangles are clipped to their monitors; hidden tabs and minimized windows are excluded. Cancelling never captures a fallback window.

<code>Super + left/right mouse</code> moves/resizes windows; <code>Super + wheel</code> skips empty tags. Natural scrolling, tap-to-click, and disable-while-typing match the existing trackpad settings. Three-finger horizontal swipes navigate occupied tags; four-finger up/down opens/closes overview. Media, microphone mute, and brightness bindings work while locked.

Outputs default to their preferred mode at 2x scale. Use <code>wlr-randr</code> to inspect or temporarily adjust them. Persist rules in the writable <code>~/.config/mango/monitors.conf</code>, for example <code>monitor_rule=name:^DP-2$,scale:1.5</code>, then reload. This include is read before the fallback rule and takes precedence. nwg-displays remains available for Hyprland/niri.

### Umbriel bindings and features

Uses Umbriel 1.1.0 and <code>xdg-desktop-portal-umbriel</code> from the locked nixpkgs, without another Flake input. Select **Umbriel** in Noctalia Greeter. Umbriel starts its shipped <code>umbriel.service</code> and <code>umbriel-session.target</code> to bring up Noctalia, Fcitx5, the authentication agent, and portals, and watches its TOML configuration for live reloads.

Noctalia's built-in <code>umbriel</code> template is enabled by default. <code>home/umbriel.toml</code> places <code>noctalia.toml</code> last in <code>[include.optional]</code> and omits hardcoded color tables so Noctalia's apply hook leaves the read-only symlink untouched while applying its palette; the custom undo hook clears only the writable <code>~/.config/umbriel/noctalia.toml</code>. Visual styling keeps 10px corners, 2px borders, 4-pass neutral blur (with <code>blur_optimized = false</code> on floating windows so they blur live windows behind them while tiled windows and overview keep the cached wallpaper blur), Kitty/Dolphin/Luciole glass opacity, unblurred transparent Noctalia bars, and automatic server-side title bars in the <code>stacking</code> layout only (with circular control buttons even when <code>Super + Shift + G</code> disables window rounding). A companion <code>umbriel-stacking-focus.service</code> switches <code>input.focus.follows_mouse</code> to <code>"off"</code> (click-to-focus and raise) whenever the focused workspace is in <code>stacking</code> mode and restores <code>"sloppy"</code> on tiling layouts, and <code>Super + Shift + G</code> (<code>toggle-gaps</code>) restores the focused workspace's runtime layout override after reloading.

Common shortcuts match Hyprland and niri. Umbriel also supports per-workspace layouts, workspace and spread overviews, tab groups, named scratchpads, windowed fullscreen, minimizing floating windows, and screen zoom.

| Binding | Action |
| --- | --- |
| <code>Super + T/E/C/B</code>, <code>Super + A/V</code>, <code>Super + Shift + A</code> | Kitty/Luciole/VS Code/Firefox, launcher/clipboard/Control Center; <code>Super + Shift + T</code> launches a floating terminal; <code>Super + Shift + D</code> opens Umbriel Displays |
| <code>Super + Q</code> / <code>Alt + F4</code>, <code>Super + Alt + F4</code> | Close window / force-kill client |
| <code>Super + W</code>, <code>Super + Shift + V</code>, <code>Super + Ctrl + W</code> | Toggle floating / switch focus between floating and tiled / toggle pin |
| <code>Super + F</code>, <code>Super + M</code>, <code>Super + Shift + F</code> / <code>Super + F11</code> | Maximize column or tile / maximize to usable edges / fullscreen |
| <code>Super + Alt + F</code> | Windowed fullscreen (Umbriel feature: keep fullscreen video inside its tile) |
| <code>Super + N</code> / <code>Super + Shift + N</code>, <code>Super + Ctrl + D</code> | Minimize/restore floating windows, toggle show-desktop (Umbriel feature) |
| <code>Super + Alt + L</code>, <code>Super + Shift + E</code> | Noctalia lock / quit Umbriel (with confirmation) |
| <code>Alt + Tab</code>, <code>Super + Tab</code>, <code>Super + Alt + Tab</code> | Noctalia window switcher / previous workspace / previously focused window |
| <code>Super + arrows</code> or <code>H/J/K/L</code> | Directional focus (including from floating windows); add <code>Ctrl</code> to move columns/windows or step floating windows by 50px; <code>Super + Shift + arrows</code> resizes primary/secondary extent |
| <code>Super + Shift + H/J/K/L</code>, <code>Super + Ctrl + Shift + arrows/HJKL</code> | Focus monitors / move column to monitor |
| <code>Super + 1…0</code> / with <code>Shift</code> | Focus dynamic workspaces 1–10 / move column to workspace |
| <code>Super + PageUp/PageDown</code> or <code>I/U</code> | Adjacent workspaces; add <code>Ctrl</code> to move columns; add <code>Shift</code> to reorder workspaces; <code>Super + wheel</code> matches |
| <code>Super + O</code>, <code>Super + Shift + O</code> | Workspace overview / live window Spread Overview across workspaces and outputs |
| <code>Super + \</code>, <code>Super + Shift + \</code> | Toggle tabbed column / show or hide tab bar |
| <code>Super + Alt + Left/Right</code> / with <code>Shift</code> | Focus previous/next tab / reorder tabs |
| <code>Super + [/]</code>, <code>Super + ,/.</code> | Consume or expel left/right; pull neighboring window from left/right |
| <code>Super + R</code> / with <code>Shift</code> / with <code>Ctrl</code>, <code>Super + -/=</code> / with <code>Shift</code> | Cycle primary/secondary presets; adjust primary/secondary extent by 10% |
| <code>Super + Home/End</code>, <code>Super + G</code> / <code>Ctrl + G</code> / <code>Shift + G</code>, <code>Super + middle mouse</code> | First/last column (with <code>Ctrl</code> to move), center column / floating window / toggle window gaps and rounding, hold to pan the scrolling strip |
| <code>Super + Space</code>, <code>Super + Alt + Space</code>, <code>Super + Alt + S/D/M/K</code> | Cycle layout / open Umbriel Companion panel / select scrolling, dwindle, master, or stacking per workspace |
| <code>Super + Alt + J</code>, <code>Super + Ctrl + =/-</code> | Toggle dwindle split direction / increase or decrease master count |
| <code>Super + S</code> / with <code>Shift</code> / with <code>Ctrl</code>, <code>Super + `</code> | Toggle general scratchpad / move in or out / cycle one window at a time; grave toggles an auto-launching Kitty scratchpad |
| <code>Super + Alt + =/-/0</code>, <code>Super + Alt + wheel</code> | Pointer-centered native zoom in / out / reset (matching Hyprland) |
| <code>Super + P</code> / <code>Ctrl+P</code> / <code>Alt+P</code> / <code>Print</code>, <code>Super + Shift + P</code> | Shared <code>screenshot</code> script (area or click-window / frozen / output / all) and color picker |
| <code>Super + /</code> / <code>Super + Shift + /</code>, <code>Super + Ctrl + Shift + R</code> | Noctalia <code>soul/umbriel-keybinds</code> bilingual grouped cheatsheet / reload configuration |

<code>home/umbriel.nix</code> writes the bundled shader presets and pools to <code>~/.config/umbriel/effects.toml</code>. Global effects are off by default. <code>Super + left/right mouse</code> drag/resize and tiled edge resizing are built into Umbriel; three-finger swipes navigate workspaces or pan the strip, while four-finger up/down opens the spread overview and workspace overview. Display settings are managed graphically by the Noctalia [Umbriel Displays](https://noctalia.dev/plugins/community/umbriel-displays) (<code>prponkshe/umbriel-displays</code>) plugin, persisting changes directly to <code>~/.config/umbriel/outputs.toml</code> (including arrangement, HDR/VRR, and watchdog recovery); <code>wlr-randr</code> also works for temporary adjustments.

### Runtime-generated configuration

- Noctalia writes <code>~/.config/niri/noctalia.kdl</code>, <code>~/.config/mango/noctalia.conf</code>, and <code>~/.config/umbriel/noctalia.toml</code>.
- nwg-displays writes <code>~/.config/niri/monitor.kdl</code> and Hyprland monitor/workspace Lua modules; Hyprland persists its <code>Super + Shift + G</code> gap/rounding toggle to <code>~/.config/hypr/gaps.lua</code>.
- Home Manager creates niri's writable include files (<code>noctalia.kdl</code>, <code>monitor.kdl</code>, <code>gaps.kdl</code>) on first activation while keeping the main <code>config.kdl</code> declarative.
- Mango activation creates writable <code>noctalia.conf</code>, <code>monitors.conf</code>, and <code>gaps.conf</code> includes; Home Manager manages the main <code>config.conf</code>.
- Umbriel activation creates writable <code>noctalia.toml</code>, <code>outputs.toml</code>, and <code>gaps.toml</code> includes; Home Manager manages <code>config.toml</code> and <code>effects.toml</code>.
- Rime Ice is supplied by nixpkgs through the `rimeDataPkgs` option of fcitx5-rime; user dictionaries and compiled data remain in the user directory.
- At runtime, sops-nix derives an Age key from the host SSH Ed25519 key. <code>.sops.yaml</code> declares GPG and Age recipients for <code>secrets/*.yaml</code>, but no concrete secret file exists yet.
- <code>/var/lib/sbctl</code> stores this machine's Secure Boot private keys. Keep a safe offline backup, but never commit them to the repository.

### License

MIT
