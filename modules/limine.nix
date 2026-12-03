{
  config,
  lib,
  modulesPath,
  ...
}:
let
  upstreamDir = /. + "${toString modulesPath}/system/boot/loader/limine";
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
              if toString args.src == "${toString upstreamDir}/limine-install.py" then
                args
                // {
                  src =
                    (pkgs.applyPatches {
                      name = "limine-installer-source";
                      src = upstreamDir;
                      patches = [ ./patches/limine-menu.patch ];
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
      secureBoot = {
        enable = true;
        autoGenerateKeys = true;
        autoEnrollKeys.enable = false;
      };

      extraEntries = ''
        /Windows Boot Manager
          protocol: efi
          path: guid(${config.boot.loader.limine.windowsEfiPartuuid}):/EFI/Microsoft/Boot/bootmgfw.efi
      '';
    };
  };
}
