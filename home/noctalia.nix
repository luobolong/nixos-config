{
  isLaptop,
  lib,
  pkgs,
  ...
}:
let
  # Keep the bar transparent and unblurred. Attached panels manage their own blur.
  commonBar = {
    background_opacity = 0.0;
    border_width = 0.0;
    capsule = true;
    capsule_border = "outline_variant";
    capsule_foreground = "#FFFFFF";
    capsule_opacity = 0.3;
    capsule_padding = if isLaptop then 7.0 else 10.0;
    capsule_radius = 80;
    capsule_thickness = 1.0;
    color = "#FFFFFF";
    compositor_blur = false;
    hover_highlight = true;
    panel_overlap = -2;
    font_family = "JetBrainsMono Nerd Font";
    margin_ends = if isLaptop then 0 else 14;
    margin_edge = 5;
    scale = 1.1;
    shadow = false;
    thickness = 26;
    end =
      if isLaptop then
        [
          "tray"
          "network"
          "bluetooth"
          "volume"
          "battery"
          "notifications"
          "clock"
          "session"
        ]
      else
        [
          "tray"
          "volume"
          "notifications"
          "clock"
          "session"
        ];
  }
  // lib.optionalAttrs isLaptop {
    capsule_border_width = 0.5;
    font_scale = 0.9;
    margin_opposite_edge = 0;
    padding = 8;
    widget_spacing = 3;
  };
  start = [
    "settings"
    "wallpaper"
    "mpvpaper"
    "active_window"
  ];
  workspaceLayout = {
    inherit start;
    center = [ "workspaces" ];
  };
  layouts = {
    # Preserve the widget IDs used by Noctalia's saved settings.
    umbriel = {
      start = [ "umbriel_companion" ] ++ start;
      center = [
        "taskbar_2"
        "bar"
      ];
    };
    niri = {
      inherit start;
      center = [ "taskbar_2" ];
    };
    hyprland = workspaceLayout;
    mango = workspaceLayout;
  };

  # Noctalia appends unlisted bars to bar.order. Keep just the Umbriel bar
  # enabled as a fallback, then switch to the selected bar at login.
  toml = pkgs.formats.toml { };
  fallback = toml.generate "noctalia-bar-fallback.toml" {
    bar = lib.mapAttrs (name: _: { enabled = name == "umbriel"; }) layouts;
  };
  selectors = lib.mapAttrs (
    active: _:
    toml.generate "noctalia-${active}.toml" {
      bar = {
        order = [ active ];
      }
      // lib.optionalAttrs (active != "umbriel") {
        umbriel.enabled = false;
        ${active}.enabled = true;
      };
    }
  ) layouts;
  profiles = pkgs.linkFarm "noctalia-bar-profiles" {
    "wm-.toml" = selectors.umbriel;
    "wm-umbriel.toml" = selectors.umbriel;
    "wm-Umbriel.toml" = selectors.umbriel;
    "wm-niri.toml" = selectors.niri;
    "wm-Niri.toml" = selectors.niri;
    "wm-Hyprland.toml" = selectors.hyprland;
    "wm-hyprland.toml" = selectors.hyprland;
    "wm-mango.toml" = selectors.mango;
    "wm-mango:wlroots.toml" = selectors.mango;
    "wm-Mango.toml" = selectors.mango;
  };
  controlCenterCentered = pkgs.writeShellApplication {
    name = "noctalia-control-center-centered";
    runtimeInputs = with pkgs; [
      coreutils
      jq
      noctalia
      util-linux
    ];
    text = builtins.readFile ./scripts/noctalia-control-center-centered.sh;
  };
  pickWindow = pkgs.writeShellApplication {
    name = "noctalia-pick-window";
    runtimeInputs = with pkgs; [
      coreutils
      grim
      hyprland
      jq
      mango
      niri
      noctalia
      slurp
      umbriel
      wayfreeze
    ];
    text = builtins.readFile ./scripts/noctalia-pick-window.sh;
  };
in
{
  home.packages = [
    pkgs.bitwarden-cli
    controlCenterCentered
    pickWindow
  ];

  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    settings = {
      include.files = [
        "${fallback}"
        "${profiles}/wm-$XDG_CURRENT_DESKTOP.toml"
      ];
      bar = lib.mapAttrs (_: layout: commonBar // layout) layouts;
      # Float panels instead of attaching them to the transparent bar, avoiding
      # the hardcoded concave top corner flares on attached panels. Keep
      # Control Center at "auto" so `open_near_click_control_center` works for
      # bar widget clicks (Noctalia ignores it when a fixed floating position
      # is configured); `Super+Shift+A` uses `noctalia-control-center-centered`
      # to open it centered.
      shell.panel = {
        control_center_placement = "floating";
        control_center_position = "auto";
        open_near_click_control_center = true;
        open_near_click_wallpaper = true;
        session_placement = "floating";
        wallpaper_placement = "floating";
      };
      plugins.enabled = [
        "noctalia/mpvpaper"
        "h465855hgg/lyrics"
        "noctalia/bitwarden"
        "kenn/keybind-cheatsheet"
        "prponkshe/umbriel-displays"
        "noctalia/umbriel-companion"
        "soul/umbriel-keybinds"
        "jslandau/unified-taskbar"
        "samxu29/umbriel-scratchpad"
      ];
      plugin_settings = {
        "h465855hgg/lyrics" = {
          selector_placement = "floating";
          welcome_placement = "floating";
        };
        "noctalia/mpvpaper" = {
          picker_placement = "floating";
          picker_open_near_click = true;
        };
        "noctalia/umbriel-companion".panel_placement = "floating";
        "prponkshe/umbriel-displays".panel_placement = "floating";
      };
      widget = {
        mpvpaper.type = "noctalia/mpvpaper:mpvpaper";
        lyrics.type = "h465855hgg/lyrics:lyrics";
        umbriel_companion.type = "noctalia/umbriel-companion:bar";
        taskbar_2 = {
          type = "jslandau/unified-taskbar:taskbar";
          capsule = false;
          font_scale = 1.25;
          scale = 0.7;
          workspace_label_mode = "initial";
        }
        // lib.optionalAttrs isLaptop {
          max_width = 600;
        };
        bar = {
          type = "samxu29/umbriel-scratchpad:bar";
          capsule = false;
          group_capsule = false;
          icon_size = 14.0;
          show_label = false;
          single_icon_per_app = true;
        };
        clock.format = if isLaptop then "{:%H:%M}" else "{:%m/%d %H:%M}";
        workspaces = {
          capsule_border_width = 0.5;
          hide_when_empty = true;
          inactive_pill_size = 1.15;
          scale = 1.05;
        };
      }
      // lib.optionalAttrs isLaptop {
        active_window.max_length = 200;
        network.show_label = false;
      };
    };
  };
}
