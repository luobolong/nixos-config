{
  config,
  inputs,
  lib,
  pkgs,
  username,
  ...
}:
let
  extraPackages = import ../packages { inherit inputs pkgs; };
  dolphinUiStyle = pkgs.writeText "dolphin-ui.qss" ''
    QWidget {
      font-size: 9pt;
    }

    QDockWidget#placesDock {
      min-height: 350px;
    }
  '';
  dolphin = pkgs.symlinkJoin {
    name = "dolphin-compact";
    paths = [ pkgs.kdePackages.dolphin ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/dolphin" \
        --add-flags "-stylesheet ${dolphinUiStyle}"
    '';
  };
  # Electron falls back to XWayland unless the ozone platform is forced. The
  # NIXOS_OZONE_WL switch only reaches terminals here, not applications started
  # by the compositor, so the launchers carry the Wayland flags themselves.
  spotify = pkgs.symlinkJoin {
    name = "spotify-wayland";
    paths = [ pkgs.spotify ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/spotify" \
        --add-flags "--ozone-platform=wayland" \
        --add-flags "--enable-features=WaylandWindowDecorations" \
        --add-flags "--enable-wayland-ime" \
        --add-flags "--wayland-text-input-version=3"
    '';
  };
  chatgpt = pkgs.symlinkJoin {
    name = "chatgpt-wayland";
    paths = [ pkgs.chatgpt ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/chatgpt" \
        --add-flags "--ozone-platform=wayland" \
        --add-flags "--enable-features=WaylandWindowDecorations" \
        --add-flags "--enable-wayland-ime=true"
    '';
  };
  screenshotSlurp = pkgs.slurp.overrideAttrs (oldAttrs: {
    patches = (oldAttrs.patches or [ ]) ++ [ ../packages/patches/slurp-drag-threshold.patch ];
  });
  screenshotGrimblast = pkgs.grimblast.override { slurp = screenshotSlurp; };
  screenshot = pkgs.writeShellApplication {
    name = "screenshot";
    runtimeInputs = with pkgs; [
      coreutils
      grim
      screenshotGrimblast
      jq
      libnotify
      mango
      niri
      satty
      screenshotSlurp
      umbriel
      wayfreeze
      wl-clipboard
      xdg-user-dirs
    ];
    text = builtins.readFile ./scripts/screenshot.sh;
  };
  niriSmartDirection = pkgs.writeShellApplication {
    name = "niri-smart-direction";
    runtimeInputs = with pkgs; [
      jq
      niri
    ];
    text = builtins.readFile ./scripts/niri-smart-direction.sh;
  };
  toggleGaps = pkgs.writeShellApplication {
    name = "toggle-gaps";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      jq
      mango
      niri
      umbriel
    ];
    text = builtins.readFile ./scripts/toggle-gaps.sh;
  };
in
{
  imports = [
    ./zsh.nix
    ./mango.nix
    ./umbriel.nix
    ./noctalia-templates.nix
    ./noctalia-app-themes.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "25.11";
    pointerCursor = {
      enable = true;
      name = "Bibata-Modern-Ice";
      package = pkgs.bibata-cursors;
      size = 28;
      gtk.enable = true;
      x11.enable = true;
    };
    packages = with pkgs; [
      # Desktop applications
      vscode
      antigravity-hub
      extraPackages.typedown
      intellij-idea
      datagrip
      goland
      spotify
      discord
      telegram-desktop
      cc-switch
      dolphin
      kdePackages.okular
      kdePackages.gwenview
      kdePackages.ark
      kdePackages.baloo-widgets
      kdePackages.ffmpegthumbs
      kdePackages.kio-extras
      firefox
      localsend
      mission-center
      pavucontrol
      extraPackages.audiomonitor

      # Gaming tools
      wineWow64Packages.full
      gamescope
      mangohud

      # Wayland desktop tools
      wl-clipboard
      hyprpicker
      screenshotGrimblast
      grim
      screenshotSlurp
      screenshot
      niriSmartDirection
      toggleGaps
      brightnessctl
      playerctl
      mpv
      mpvpaper
      networkmanagerapplet
      nwg-displays
      wlr-randr
      xwayland-satellite
      xlsclients

      # Terminal and file search tools
      fastfetch
      btop
      extraPackages.bili-danmaku-tui
      ripgrep
      fd
      file
      tree
      which
      lsof

      # Data processing, transfer, and archive tools
      jq
      yq-go
      rsync
      zip
      unzip
      p7zip

      # Hardware, storage, and network diagnostics
      duf
      pciutils
      usbutils
      smartmontools
      nvme-cli
      lm_sensors
      dnsutils

      # Routine NixOS maintenance tools
      nh
      nix-output-monitor
      nvd

      # Development, build, and language tools
      cmake
      pkg-config
      shellcheck
      gcc
      gnumake
      nodejs
      python3
      lua-language-server
      nil
      nixfmt
      nix-update
      codex
      chatgpt
      claude-code
      deepseek-harness
      antigravity-cli
      sops
    ];
    preferXdgDirectories = true;
  };

  programs.home-manager.enable = true;
  programs.lutris = {
    enable = true;
    extraPackages = with pkgs; [
      umu-launcher
      # Lutris 0.5.22 calls /usr/bin/vulkaninfo inside its FHS environment.
      vulkan-tools
      gamescope
      mangohud
    ];
    protonPackages = [ pkgs.proton-ge-bin ];
    winePackages = [ pkgs.wineWow64Packages.full ];
    defaultWinePackage = pkgs.proton-ge-bin;
  };
  programs.obs-studio = {
    enable = true;
    plugins = [ pkgs.obs-studio-plugins.obs-bilibili-stream ];
  };
  programs.java = {
    enable = true;
    # OpenJDK includes lib/src.zip for IDE source navigation.
    package = pkgs.openjdk25;
  };
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "luobolong";
        email = "benjcarrot@gmail.com";
        signingKey = "223526AB6B297BE2";
      };
      commit.gpgSign = true;
    };
  };
  programs.gpg.enable = true;
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };
  dconf.settings."org/gnome/desktop/wm/preferences".button-layout = ":minimize,maximize,close";
  gtk = {
    enable = true;
    colorScheme = "dark";
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
    gtk3.extraConfig.gtk-decoration-layout = ":minimize,maximize,close";
    gtk4.extraConfig.gtk-decoration-layout = ":minimize,maximize,close";
  };
  qt = {
    enable = true;
    platformTheme.name = "qtct";
    style.name = "Fusion";
    qt5ctSettings.Appearance = {
      color_scheme_path = "${config.xdg.configHome}/qt5ct/colors/noctalia.conf";
      custom_palette = true;
      icon_theme = "Papirus-Dark";
      standard_dialogs = "default";
      style = "Fusion";
    };
    qt6ctSettings.Appearance = {
      color_scheme_path = "${config.xdg.configHome}/qt6ct/colors/noctalia.conf";
      custom_palette = true;
      icon_theme = "Papirus-Dark";
      standard_dialogs = "default";
      style = "Fusion";
    };
  };
  programs.kitty = {
    enable = true;
    settings = {
      font_family = "JetBrainsMono Nerd Font";
      bold_font = "auto";
      italic_font = "auto";
      bold_italic_font = "auto";
      font_size = 11;
      window_padding_width = 15;
      remember_window_size = false;
      enable_audio_bell = "no";
      cursor_trail = 1;
      background_opacity = "0.90";
      dynamic_background_opacity = true;
      confirm_os_window_close = 0;
    };
  };
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withPython3 = false;
    withRuby = false;
    extraPackages = with pkgs; [
      nodejs
      tree-sitter
      glow
    ];
  };

  xdg = {
    enable = true;
    terminal-exec = {
      enable = true;
      settings = {
        Hyprland = [ "kitty.desktop" ];
        niri = [ "kitty.desktop" ];
        umbriel = [ "kitty.desktop" ];
        default = [ "kitty.desktop" ];
      };
    };
    mimeApps = {
      enable = true;
      defaultApplications = {
        "inode/directory" = [ "org.kde.dolphin.desktop" ];
        "application/pdf" = [ "okularApplication_pdf.desktop" ];
        "application/epub+zip" = [ "okularApplication_epub.desktop" ];
        "image/jpeg" = [ "org.kde.gwenview.desktop" ];
        "image/png" = [ "org.kde.gwenview.desktop" ];
        "image/gif" = [ "org.kde.gwenview.desktop" ];
        "image/webp" = [ "org.kde.gwenview.desktop" ];
        "image/svg+xml" = [ "org.kde.gwenview.desktop" ];
        "text/plain" = [ "code.desktop" ];
        "audio/mpeg" = [ "mpv.desktop" ];
        "audio/flac" = [ "mpv.desktop" ];
        "audio/ogg" = [ "mpv.desktop" ];
        "audio/x-wav" = [ "mpv.desktop" ];
        "video/mp4" = [ "mpv.desktop" ];
        "video/x-matroska" = [ "mpv.desktop" ];
        "video/webm" = [ "mpv.desktop" ];
        "application/zip" = [ "org.kde.ark.desktop" ];
        "application/x-7z-compressed" = [ "org.kde.ark.desktop" ];
        "application/vnd.rar" = [ "org.kde.ark.desktop" ];
        "application/x-tar" = [ "org.kde.ark.desktop" ];
        "text/html" = [ "firefox.desktop" ];
        "application/xhtml+xml" = [ "firefox.desktop" ];
        "x-scheme-handler/http" = [ "firefox.desktop" ];
        "x-scheme-handler/https" = [ "firefox.desktop" ];
      };
    };
    userDirs = {
      enable = true;
      createDirectories = true;
      setSessionVariables = true;
      projects = "${config.home.homeDirectory}/Workspace";
    };
  };

  # Keep the network and Bluetooth services available without starting their
  # legacy tray applets automatically; Noctalia provides the desktop controls.
  xdg.configFile."autostart/nm-applet.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=NetworkManager Applet
    Hidden=true
  '';
  xdg.configFile."autostart/blueman.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Blueman Applet
    Hidden=true
  '';

  xdg.configFile."nvim" = {
    source = inputs.astronvim;
    recursive = true;
  };
  xdg.configFile."nvim/lua/plugins/absolute-line-numbers.lua".text = (
    builtins.readFile ./scripts/absolute-line-numbers.lua
  );
  xdg.configFile."nvim/lua/plugins/markdown-preview.lua".text = (
    builtins.readFile ./scripts/markdown-preview.lua
  );

  # Mirror HyDE's compact Dolphin layout.
  xdg.configFile."dolphinrc".text = ''
    MenuBar=Disabled

    [General]
    ShowSelectionToggle=false
    ShowStatusBar=false

    [IconsMode]
    MaximumTextLines=1
    PreviewSize=112

    [InformationPanel]
    dateFormat=ShortFormat

    [KFileDialog Settings]
    Places Icons Auto-resize=false
    Places Icons Static Size=16

    [MainWindow]
    MenuBar=Disabled
    ToolBarsMovable=Disabled

    [MainWindow][Toolbar mainToolBar]
    IconSize=16
    ToolButtonStyle=IconOnly

    [PlacesPanel]
    IconSize=16

    [Toolbar mainToolBar]
    ToolButtonStyle=IconOnly
  '';

  # Dolphin stores dock placement and visibility separately from dolphinrc.
  # Keep the Places and Information panels on the right, with the unavailable
  # Konsole terminal panel hidden.
  xdg.stateFile."dolphinstaterc" = {
    force = true;
    text = ''
      [State]
      State=AAAA/wAAAAD9AAAAAwAAAAAAAACTAAAD4PwCAAAAAfsAAAAWAGYAbwBsAGQAZQByAHMARABvAGMAawAAAAAA/////wAAAAAA////AAAAAQAAALUAAAJy/AIAAAAC+wAAABQAcABsAGEAYwBlAHMARABvAGMAawEAAAAAAAAA+gAAAEEA////+wAAABAAaQBuAGYAbwBEAG8AYwBrAQAAAQEAAAFxAAAA1wD///8AAAADAAAFXgAAATv8AQAAAAH7AAAAGAB0AGUAcgBtAGkAbgBhAGwARABvAGMAawAAAAAAAAAFXgAAAI0A////AAAEogAAAnIAAAAEAAAABAAAAAgAAAAI/AAAAAEAAAABAAAAAQAAABYAbQBhAGkAbgBUAG8AbwBsAEIAYQByAwAAAAD/////AAAAAAAAAAA=
    '';
  };

  xdg.configFile."satty/config.toml".text = ''
    [general]
    fullscreen = false
    early-exit = ["save", "save-as"]
    corner-roundness = 12
    initial-tool = "brush"
    annotation-size-factor = 1
    copy-command = "wl-copy --type image/png"
    actions-on-enter = ["save-to-clipboard", "exit"]
    actions-on-escape = ["exit"]
    save-after-copy = false

    [font]
    # Satty 0.22 misreads Fontconfig's named-instance index for variable Noto CJK.
    # Use the installed static Sarasa face so Chinese glyphs load correctly.
    family = "Sarasa Gothic SC"
    style = "Regular"

    [color-palette]
    palette = [
        "#ff0000ff",
        "#ffaa00ff",
        "#ffff00ff",
        "#00cc66ff",
        "#0088ffff",
        "#ffffffFF",
        "#000000FF",
    ]
  '';

  # Schemas and dictionaries are supplied by fcitx5-rime's rimeDataPkgs.
  xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
    patch:
      __include: rime_ice_suggestion:/
      menu/page_size: 7
  '';

  # Keep niri's runtime-generated includes writable and available on first login.
  # The noctalia.kdl file also signals to Noctalia that config.kdl already includes it.
  home.activation.ensureNiriRuntimeIncludes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD mkdir -p ${config.xdg.configHome}/niri
    for file in noctalia.kdl monitor.kdl gaps.kdl; do
      if [[ ! -f ${config.xdg.configHome}/niri/$file ]]; then
        $DRY_RUN_CMD touch ${config.xdg.configHome}/niri/$file
      fi
    done
  '';

  xdg.configFile."fcitx5/profile".text = ''
    [Groups/0]
    Name=Default
    Default Layout=us
    DefaultIM=rime

    [Groups/0/Items/0]
    Name=keyboard-us
    Layout=

    [Groups/0/Items/1]
    Name=rime
    Layout=

    [GroupOrder]
    0=Default
  '';

  xdg.configFile."fcitx5/conf/classicui.conf".text = ''
    # Horizontal candidate list
    Vertical Candidate List=False

    # Scale according to each display's DPI
    PerScreenDPI=True

    Font="Noto Sans 12"
    Theme=catppuccin-mocha-sapphire
  '';

  wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;
    systemd.enable = true;
    configType = "lua";
    extraConfig = builtins.readFile ./hyprland.lua;
  };

  # This file is fully managed here. Replace an existing copy directly so a
  # stale .hm-backup from an earlier activation cannot block future rebuilds.
  xdg.configFile."niri/config.kdl" = {
    source = ./niri.kdl;
    force = true;
  };

  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    # Keep the bar transparent and unblurred while giving capsules a subtle fill;
    # their outline and hover feedback remain visible, and attached dropdown panels
    # still publish their own ext-background-effect blur regions.
    settings.bar = {
      order = [ "default" ];
      default = {
        background_opacity = 0.0;
        border_width = 0.0;
        capsule = true;
        capsule_border = "outline_variant";
        capsule_foreground = "#FFFFFF";
        capsule_opacity = 0.3;
        capsule_padding = 10.0;
        capsule_radius = 80;
        capsule_thickness = 1.0;
        color = "#FFFFFF";
        compositor_blur = false;
        enabled = true;
        hover_highlight = true;
        panel_overlap = 3;
        font_family = "JetBrainsMono Nerd Font";
        font_scale = 0.9;
        margin_ends = 0;
        margin_edge = 5;
        margin_opposite_edge = 0;
        padding = 10;
        scale = 1.1;
        shadow = false;
        start = [
          "launcher"
          "settings"
          "workspaces"
          "umbriel_companion"
          "active_window"
        ];
        center = [ "clock" ];
        end = [
          "media"
          "lyrics"
          "tray"
          "wallpaper"
          "network"
          "bluetooth"
          "volume"
          "battery"
          "notifications"
          "session"
        ];
        thickness = 26;
      };
    };
    settings.plugins.enabled = [
      "noctalia/mpvpaper"
      "noctalia/umbriel-companion"
      "h465855hgg/lyrics"
      "kenn/keybind-cheatsheet"
      "prponkshe/umbriel-displays"
      "soul/umbriel-keybinds"
    ];
    settings.widget.mpvpaper.type = "noctalia/mpvpaper:mpvpaper";
    settings.widget.lyrics.type = "h465855hgg/lyrics:lyrics";
    settings.widget.umbriel_companion.type = "noctalia/umbriel-companion:bar";
  };

  # Dolphin delegates removable and secondary-drive mounts to UDisks2, which
  # needs a PolicyKit authentication agent in the graphical user session.
  services.hyprpolkitagent.enable = true;
  services.mako.enable = false;
  services.gpg-agent = {
    enable = true;
    enableZshIntegration = true;
    pinentry.package = pkgs.pinentry-qt;
  };
  services.ssh-agent.enable = true;

  # Prefer declarative packages over older standalone installs in ~/.local/bin.
  home.sessionPath = [
    "${config.home.profileDirectory}/bin"
    "$HOME/.local/bin"
  ];
  home.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    TERMINAL = "kitty";
  };
}
