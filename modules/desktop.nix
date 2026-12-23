{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    # Keep text-input focus in sync with keyboard focus on layer surfaces.
    # https://github.com/hyprwm/Hyprland/discussions/16959
    package = pkgs.hyprland.overrideAttrs (oldAttrs: {
      patches = (oldAttrs.patches or [ ]) ++ [ ./patches/hyprland-fix-layer-text-input-focus.patch ];
    });
  };
  # Install Hyprlock and its PAM service directly. The programs.hyprlock module
  # also enables Hypridle automatically, which is intentionally not wanted.
  environment.systemPackages = [ pkgs.hyprlock ];
  security.pam.services.hyprlock = { };

  programs.niri = {
    enable = true;
  };

  programs.mango.enable = true;
  # Mango 0.18 imports its Wayland/IPC environment and starts this target
  # itself. Install the shipped unit so graphical-session services follow it.
  systemd.packages = [ config.programs.mango.package ];

  programs.umbriel.enable = true;

  programs.linuxqq-wayland-fix = {
    enable = true;
    qq = pkgs.qq.override {
      commandLineArgs = lib.concatStringsSep " " [
        "--ozone-platform=wayland"
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ];
    };
  };

  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
  };

  programs.dconf.enable = true;

  services.displayManager.noctalia-greeter.enable = true;
  services.turing-screen.enable = true;

  xdg.portal = {
    enable = true;
    # Correct the interface spelling in nixpkgs' Mango portal defaults.
    config.mango."org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services.blueman.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true;
  security.polkit.enable = true;
  # Btrfs Assistant's launcher uses pkexec to request administrator privileges.
  security.polkit.enablePkexecWrapper = true;
  services.udisks2.enable = true;

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        (fcitx5-rime.override { rimeDataPkgs = [ rime-ice ]; })
        fcitx5-gtk
        qt6Packages.fcitx5-configtool
        catppuccin-fcitx5
      ];
    };
  };

  # Wayland sessions do not consistently launch XDG autostart entries.
  # Start Fcitx explicitly as a user service after the graphical session exists.
  systemd.user.services.fcitx5 = {
    description = "Fcitx 5 input method";
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${config.i18n.inputMethod.package}/bin/fcitx5";
      Restart = "on-failure";
      RestartSec = "2s";
    };
    wantedBy = [ "graphical-session.target" ];
  };

  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      inter
      source-serif
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      noto-fonts-monochrome-emoji
      sarasa-gothic
      nerd-fonts.cousine
      nerd-fonts.jetbrains-mono
    ];
    fontconfig = {
      localConf = builtins.readFile ./fonts.conf;
      defaultFonts = {
        sansSerif = [ ];
        serif = [ ];
        monospace = [ ];
        emoji = [ ];
      };
    };
  };
}
