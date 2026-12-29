{
  inputs,
  isLaptop,
  username,
  ...
}:
{
  imports = [
    ./disk-config.nix
    ./hardware-configuration.nix
    ../../modules/clash-verge.nix
    ../../modules/core.nix
    ../../modules/desktop.nix
    ../../modules/limine.nix
    ../../modules/mihomo.nix
    ../../modules/secrets.nix
    ../../modules/snapper.nix
    ../../modules/vasmax.nix
    ../../modules/xboard-plus.nix
  ];

  # Larger default UDP buffers avoid WebRTC packet loss from bursty keyframes.
  boot.kernel.sysctl = {
    "net.core.rmem_default" = 4194304;
    "net.core.wmem_default" = 4194304;
    "net.core.rmem_max" = 16777216;
    "net.core.wmem_max" = 16777216;
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup";
    extraSpecialArgs = { inherit inputs isLaptop username; };
    users.${username} = import ../../home;
  };
}
