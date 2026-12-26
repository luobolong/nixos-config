{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    audiomonitor = {
      url = "github:luobolong/audiomonitor";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    bili-danmaku-tui = {
      url = "github:Youthdreamer/bili-danmaku-tui";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    linuxqq-wayland-fix = {
      url = "github:SHORiN-KiWATA/linuxqq-wayland-fix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    astronvim = {
      url = "github:AstroNvim/template";
      flake = false;
    };

    turing-screen = {
      url = "github:luobolong/turing-smart-screen-qt";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    typedown = {
      url = "github:DejavuMoe/TypeDown";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    xilo = {
      url = "git+https://github.com/stubbedev/xilo";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      disko,
      sops-nix,
      ...
    }:
    let
      system = "x86_64-linux";
      hostname = "nixos";
      username = "ben";
      mkHost =
        {
          hostDir,
          isLaptop,
          extraModules ? [ ],
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit
              inputs
              hostname
              username
              isLaptop
              ;
          };
          modules = [
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            inputs.linuxqq-wayland-fix.nixosModules.default
            hostDir
          ]
          ++ extraModules;
        };
      packagePkgs = self.nixosConfigurations.desktop.pkgs;
    in
    {
      nixosConfigurations = {
        desktop = mkHost {
          hostDir = ./hosts/desktop;
          isLaptop = false;
          extraModules = [
            disko.nixosModules.disko
            inputs.turing-screen.nixosModules.default
          ];
        };
        laptop = mkHost {
          hostDir = ./hosts/laptop;
          isLaptop = true;
        };
      };

      checks.${system} = {
        desktop = self.nixosConfigurations.desktop.config.system.build.toplevel;
        laptop = self.nixosConfigurations.laptop.config.system.build.toplevel;
      };

      packages.${system} =
        (import ./packages {
          inherit inputs;
          pkgs = packagePkgs;
        })
        // {
          inherit (packagePkgs)
            antigravity-cli
            chatgpt
            claude-code
            codex
            deepseek-harness
            noctalia
            rime-ice
            ;
          inherit (packagePkgs.obs-studio-plugins) obs-bilibili-stream;
          turing-screen = inputs.turing-screen.packages.${system}.default;
        };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;
    };
}
