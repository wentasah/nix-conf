{
  inputs = {
    #nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs.url = "github:wentasah/nixpkgs/ci";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.11";

    bootvine = { url = "git+https://codeberg.org/wvhulle/bootvine"; inputs.nixpkgs.follows = "nixpkgs"; };
    carla-simulator = { url = "github:CTU-IIG/carla-simulator.nix"; inputs.nixpkgs.follows = "nixpkgs-stable"; };
    celler = { url = "github:celler-cache/celler"; inputs.nixpkgs.follows = "nixpkgs"; };
    comin = { url = "github:nlewo/comin"; inputs.nixpkgs.follows = "nixpkgs"; };
    direnv-instant = { url = "github:Mic92/direnv-instant"; inputs.nixpkgs.follows = "nixpkgs"; };
    disko.inputs.nixpkgs.follows = "nixpkgs";
    disko.url = "github:nix-community/disko";
    emacs-overlay = { url = "github:nix-community/emacs-overlay"; inputs.nixpkgs.follows = "nixpkgs"; inputs.nixpkgs-stable.follows = "nixpkgs-stable"; };
    fast-nix-gc = { url = "github:Mic92/fast-nix-gc"; inputs.nixpkgs.follows = "nixpkgs"; };
    findrepo.url = "github:wentasah/findrepo";
    flake-compat.url = "https://flakehub.com/f/edolstra/flake-compat/1.tar.gz";
    gh-gfm-preview = { url = "github:thiagokokada/gh-gfm-preview"; inputs.nixpkgs.follows = "nixpkgs"; };
    home-manager = { url = "github:nix-community/home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    home-manager-stable = { url = "github:nix-community/home-manager/release-26.11"; inputs.nixpkgs.follows = "nixpkgs-stable"; };
    iets = { url = "github:numtide/iets"; inputs.nixpkgs.follows = "nixpkgs"; };
    jail-nix.url = "sourcehut:~alexdavid/jail.nix";
    nix-autobahn = { url = "github:Lassulus/nix-autobahn"; inputs.nixpkgs.follows = "nixpkgs"; };
    nix-index-database = { url = "github:Mic92/nix-index-database"; inputs.nixpkgs.follows = "nixpkgs"; };
    #nix-xilinx = { url = "gitlab:doronbehar/nix-xilinx"; inputs.nixpkgs.follows = "nixpkgs"; };
    nixos-hardware = { url = "github:NixOS/nixos-hardware"; inputs.nixpkgs.follows = "nixpkgs"; };
    notify-while-running = { url = "github:wentasah/notify-while-running"; flake = false; };
    novaboot = { url = "github:wentasah/novaboot/nfs"; inputs.nixpkgs.follows = "nixpkgs"; };
    quiz = { url = "git+https://gitlab.fel.cvut.cz/sojkam1/quiz"; inputs.nixpkgs.follows = "nixpkgs"; };
    ros2nix = { url = "github:wentasah/ros2nix"; inputs.nixpkgs.follows = "nixpkgs"; };
    scroll-flake = { url = "github:AsahiRocks/scroll-flake"; inputs.nixpkgs.follows = "nixpkgs"; };
    shdw = { url = "github:wentasah/shdw"; inputs.nixpkgs.follows = "nixpkgs"; };
    sops-nix = { url = "github:Mic92/sops-nix"; };
    sterm = { url = "github:wentasah/sterm"; inputs.nixpkgs.follows = "nixpkgs"; };
  };

  outputs =
    { self
    , nixpkgs
    , nixpkgs-stable
    , nixos-hardware
    , home-manager
    , home-manager-stable
    , sterm
    , notify-while-running
    , emacs-overlay
    , novaboot
    , nix-autobahn
    , shdw
    , ...
    } @ inputs:
    let
      inherit (nixpkgs) lib;

      # Flakes require ‘packages’ attribute to contain per-platform attrsets.
      # Here we explicitly define all the platforms that will be exposed.
      platforms = [
        "x86_64-linux"
        #"aarch64-linux"
      ];

      forAllPlatforms = f: lib.genAttrs platforms f;

      common-overlays = system: [
        emacs-overlay.overlay
        inputs.celler.overlays.default
        novaboot.overlays.default
        shdw.overlays.default
        sterm.overlay
        inputs.findrepo.overlays.default
        (final: prev: {
          notify-while-running = import notify-while-running { pkgs = final; };
          inherit (nix-autobahn.packages.${system}) nix-autobahn;
          flamenco = final.callPackage ./pkgs/flamenco {};
          foxglove-studio = final.callPackage ./pkgs/foxglove-studio { };
          htpasswd = final.callPackage ./pkgs/htpasswd.nix { };
          gh-gfm-preview = inputs.gh-gfm-preview.outputs.packages.${system}.default;
          nautilus-image-converter = final.callPackage ./pkgs/nautilus-image-converter.nix { };
          ros2nix = inputs.ros2nix.outputs.packages.${system}.ros2nix;
          # https://github.com/nix-community/home-manager/issues/3361#issuecomment-1324310517
          #nix-zsh-completions = prev.nix-zsh-completions.overrideAttrs (old: {  postPatch = "rm _nix"; });
          svlangserver = final.callPackage ./pkgs/svlangserver.nix { };

          # Add python packages for using in Blender Addons (prepared for 23.11)
          pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
            (python-final: python-prev: {
              pyclothoids = python-final.callPackage ./pkgs/pyclothoids.nix { };
              scenariogeneration = python-final.callPackage ./pkgs/scenariogeneration.nix { };
            })
          ];
        })
      ];
      stable-overlay =
        final: prev: {
        };

      # Create combined package set from nixpkgs and our overlays.
      mkPkgs = system: import nixpkgs {
        inherit system;
        overlays = common-overlays system;
      };
    in
    {
      # Packages to test nix-update
      legacyPackages =  forAllPlatforms mkPkgs;

      nixosConfigurations = {
        steelpick = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ({ pkgs, ... }: {
              _module.args.jail = inputs.jail-nix.lib.init pkgs;
              home-manager.extraSpecialArgs = {
                inherit inputs;
                jail = inputs.jail-nix.lib.init pkgs;
              };
            })
            ./machines/steelpick/configuration.nix
            nixos-hardware.nixosModules.common-cpu-intel
            nixos-hardware.nixosModules.common-pc-laptop
            nixos-hardware.nixosModules.common-pc-laptop-ssd
            home-manager.nixosModules.home-manager
            inputs.fast-nix-gc.nixosModules.default
            inputs.iets.nixosModules.default
            inputs.sops-nix.nixosModules.sops
            inputs.nix-index-database.nixosModules.nix-index
            inputs.scroll-flake.nixosModules.default
            {
              nixpkgs.overlays = (common-overlays "x86_64-linux") ++ [
                #inputs.nix-xilinx.overlay
                (final: prev: {
                  # Packages from stable
                  inherit (nixpkgs-stable.outputs.legacyPackages.x86_64-linux)
                    ;
                })
              ];
            }
          ];
        };

        resox = inputs.nixpkgs-stable.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            ({ pkgs, ... }: {
              _module.args.jail = inputs.jail-nix.lib.init pkgs;
              home-manager.extraSpecialArgs = {
                inherit inputs;
                jail = inputs.jail-nix.lib.init pkgs;
              };
            })
            ./machines/resox/configuration.nix
            nixos-hardware.nixosModules.common-cpu-amd-pstate
            nixos-hardware.nixosModules.common-gpu-amd
            home-manager-stable.nixosModules.home-manager
            inputs.bootvine.nixosModules.default
            inputs.fast-nix-gc.nixosModules.default
            inputs.sops-nix.nixosModules.sops
            inputs.nix-index-database.nixosModules.nix-index
            inputs.comin.nixosModules.comin
            {
              nixpkgs.overlays = (common-overlays "x86_64-linux") ++ [
                inputs.carla-simulator.overlays."0.9.15"
                stable-overlay
                (final: prev: {
                  # Packages from unstable
                  inherit (import nixpkgs {
                    system = "x86_64-linux";
                    config.allowUnfreePredicate = pkg: builtins.elem (final.lib.getName pkg) [
                      "claude-code" # to have access to newer models
                    ];
                  })
                    claude-code
                    dix
                    ;
                })
              ];
            }
          ];
        };
        lucka-ntb = nixpkgs-stable.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            inputs.comin.nixosModules.comin
            ./machines/lucka-ntb/configuration.nix
          ];
        };
        mikysak = inputs.nixpkgs-stable.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            inputs.comin.nixosModules.comin
            ./machines/mikysak/configuration.nix
            {
              nixpkgs.overlays = [
                stable-overlay
              ];
            }
          ];
          specialArgs = { inherit inputs; };
        };
        turbot = nixpkgs-stable.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            ./machines/turbot/configuration.nix
            ./machines/turbot/hardware-configuration.nix
          ];
        };
        homeassistant = nixpkgs-stable.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            nixos-hardware.nixosModules.raspberry-pi-4
            inputs.comin.nixosModules.comin
            ./machines/homeassistant/configuration.nix
            {
              nixpkgs.overlays = [ stable-overlay ];
            }
          ];
        };
        tvbox = nixpkgs-stable.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ./machines/tvbox/configuration.nix
            inputs.comin.nixosModules.comin
          ];
        };

      };

      homeConfigurations = {
        ritchie = let
          pkgs = nixpkgs.legacyPackages."x86_64-linux";
        in home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = { inherit inputs; };
          modules = [
            ./modules/home-base.nix
            ./modules/fonts.nix
            {
              # https://nix-community.github.io/home-manager/index.html#sec-usage-configuration
              home.username = "sojka";
              home.homeDirectory = "/home/sojka";
              home.stateVersion = "22.05";
              nixpkgs.config = {
                allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [
                  "aspell-dict-en-science"
                  "copilot-language-server"
                ];
                permittedInsecurePackages = [
                  "radicle-node-1.10.3"
                ];
              };
              nixpkgs.overlays = common-overlays "x86_64-linux";

              programs.zsh.envExtra = ''
                if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
                  . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
                else
                  # Load the nix environment when nix is installed via system-manager
                  local f
                  f="$(dirname $(realpath $(which nix)))/../etc/profile.d/nix-daemon.sh"
                  [ -e "$f" ] && source "$f"
                fi
              '';
              home.packages = with pkgs; [
                # Override btop to show GPU statistics
                (lib.hiPrio (writeShellScriptBin "btop" ''LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libnvidia-ml.so.1 ${btop}/bin/btop "$@"''))
                matrix-commander-rs
                webhook
              ];
            }
          ];
        };
      };

      checks.x86_64-linux = {
        lucka-ntb = self.nixosConfigurations.lucka-ntb.config.system.build.toplevel;
        mikysak = self.nixosConfigurations.mikysak.config.system.build.toplevel;
        resox = self.nixosConfigurations.resox.config.system.build.toplevel;
        ritchie = self.homeConfigurations.ritchie.activationPackage;
        steelpick = self.nixosConfigurations.steelpick.config.system.build.toplevel;
        tvbox = self.nixosConfigurations.tvbox.config.system.build.toplevel;

        # Ensure that Foxglove Studio sources remain cached
        foxglove-src = self.legacyPackages.x86_64-linux.foxglove-studio.src;
      };
      checks.aarch64-linux = {
        homeassistant = self.nixosConfigurations.homeassistant.config.system.build.toplevel;
      };
    };
}
