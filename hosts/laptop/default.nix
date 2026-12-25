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
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup";
    extraSpecialArgs = { inherit inputs isLaptop username; };
    users.${username} = import ../../home;
  };
}
