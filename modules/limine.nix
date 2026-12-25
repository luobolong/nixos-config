{
  config,
  lib,
  modulesPath,
  ...
}:
let
  upstreamDir = /. + "${toString modulesPath}/system/boot/loader/limine";
  installerSource = upstreamDir + "/limine-install.py";
  # Newer nixpkgs already generates a top-level entry for the requested system.
  hasDefaultEntry = lib.hasInfix "current_system_boot_spec = bootjson_to_bootspec" (
    builtins.readFile installerSource
  );
in
{
  disabledModules = [ "system/boot/loader/limine/limine.nix" ];
  imports = [
    (
      {
        config,
        lib,
        pkgs,
        ...
      }:
      import (upstreamDir + "/limine.nix") {
        inherit config lib;
        pkgs = pkgs // {
          # Generate the final menu before Limine hashes it and sbctl signs it.
          replaceVarsWith =
            args:
            pkgs.replaceVarsWith (
              if toString args.src == toString installerSource then
                args
                // {
                  src =
                    (pkgs.applyPatches {
                      name = "limine-installer-source";
                      src = upstreamDir;
                      patches = [
                        (if hasDefaultEntry then ./patches/limine-menu-submenu.patch else ./patches/limine-menu.patch)
                        ./patches/limine-signing-errors.patch
                      ];
                    })
                    + "/limine-install.py";
                }
              else
                args
            );
        };
      }
    )
  ];

  options.boot.loader.limine.windowsEfiPartuuid = lib.mkOption {
    type = lib.types.strMatching "[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}";
    description = "GPT partition UUID of the ESP containing Windows Boot Manager.";
  };

  config.boot.loader = {
    efi.canTouchEfiVariables = true;
    timeout = 10;

    limine = {
      enable = true;
      maxGenerations = 10;
      # Remember the last booted entry via UEFI (falling back to default_entry: NixOS).
      extraConfig = ''
        remember_last_entry: yes
      '';
      secureBoot = {
        enable = true;
        autoGenerateKeys = true;
        autoEnrollKeys.enable = false;
      };

      # https://github.com/catppuccin/limine/blob/main/themes/mocha/catppuccin-mocha-mauve.conf
      style = {
        wallpapers = [ ];
        interface = {
          brandingColor = "cba6f7";
          helpColor = "cba6f7";
          helpColorBright = "cba6f7";
        };
        graphicalTerminal = {
          palette = "1e1e2e;f38ba8;a6e3a1;f9e2af;89b4fa;f5c2e7;94e2d5;cdd6f4";
          brightPalette = "585b70;f38ba8;a6e3a1;f9e2af;89b4fa;f5c2e7;94e2d5;cdd6f4";
          background = "1e1e2e";
          foreground = "cdd6f4";
          brightBackground = "585b70";
          brightForeground = "cdd6f4";
        };
      };

      extraEntries = ''
        /Windows Boot Manager
          protocol: efi
          path: guid(${config.boot.loader.limine.windowsEfiPartuuid}):/EFI/Microsoft/Boot/bootmgfw.efi
      '';
    };
  };
}
