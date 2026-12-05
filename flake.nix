{
  description = "Nixos and Home Manager flake";

  inputs = {

    nixpkgsUnstable = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    nixpkgsStable = {
      url = "github:nixos/nixpkgs/nixos-26.05";
    };

    # Update Vaultwarden independently of the hosts' system packages.

    # Keep OpenCode current without upgrading the desktop's other packages.
    nixpkgsOpencode = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgsUnstable";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgsUnstable";
      inputs.home-manager.follows = "home-manager";
    };

    # The pinned nixpkgs Voxtype package does not yet include its GTK overlay.
    voxtype.url = "github:peteonrails/voxtype/v1.1.1";

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgsUnstable";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgsUnstable";
      inputs.rust-overlay.follows = "rust-overlay";
    };

    # Refresh overlay APIs while Lanzaboote keeps its pinned Rust toolchain.
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgsUnstable";
    };

    shared-nvim = {
      url = "github:johworks/shared-nvim";
      flake = false;
    };

  };

  outputs =
    {
      self,
      nixpkgsUnstable,
      nixpkgsStable,
      home-manager,
      shared-nvim,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      nixosLabSource =
        with nixpkgsUnstable.lib.fileset;
        toSource {
          root = ./scripts;
          fileset = unions [
            ./scripts/nixos-lab
            ./scripts/hyprland-lab/lab.py
          ];
        };

      mkPkgs =
        nixpkgsInput:
        import nixpkgsInput {
          inherit system;
          config.allowUnfree = true;
        };

      pkgsUnstable = mkPkgs nixpkgsUnstable;
      pkgsStable = mkPkgs nixpkgsStable;

      mkHost =
        {
          hostName,
          nixpkgsInput,
          extraModules ? [ ],
        }:
        nixpkgsInput.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs pkgsStable pkgsUnstable;
          };
          modules = [ (./hosts + "/${hostName}/configuration.nix") ] ++ extraModules;
        };
    in
    {
      formatter.${system} = pkgsUnstable.nixfmt;

      packages.${system} = {
        flake-checks = pkgsStable.linkFarm "flake-checks" self.checks.${system};

        nixos-lab = pkgsUnstable.writeShellApplication {
          name = "nixos-lab";
          runtimeInputs = with pkgsUnstable; [
            nix
            openssh
            git
          ];
          text = ''
            exec ${pkgsUnstable.python3}/bin/python3 ${nixosLabSource}/nixos-lab/lab.py "$@"
          '';
        };

        update-prepare = pkgsUnstable.writeShellApplication {
          name = "update-prepare";
          runtimeInputs = [
            pkgsUnstable.git
            pkgsUnstable.nix
            pkgsUnstable.nixfmt
            pkgsUnstable.openssh
            pkgsUnstable.nodejs
          ];
          text = ''
            exec ${pkgsUnstable.python3}/bin/python3 ${./scripts/updates/prepare.py} "$@"
          '';
        };

        hyprland-lab = pkgsUnstable.writeShellApplication {
          name = "hyprlab";
          runtimeInputs = with pkgsUnstable; [
            nix
            openssh
            git
          ];
          text = ''
            exec ${pkgsUnstable.python3}/bin/python3 ${./scripts/hyprland-lab}/lab.py "$@"
          '';
        };
      };

      checks.${system} = {
        certificate-filter =
          pkgsStable.runCommand "certificate-filter-tests"
            {
              nativeBuildInputs = [
                pkgsStable.python3
                pkgsStable.openssl
              ];
            }
            ''
              python3 ${./modules/nixos/common/test_cacert.py} \
                ${self.nixosConfigurations.desktop.config.security.pki.caBundle}
              touch "$out"
            '';

        nixos-lab = pkgsUnstable.runCommand "nixos-lab-tests" { } ''
          cp -r ${nixosLabSource} scripts
          chmod -R u+w scripts
          ${pkgsUnstable.python3}/bin/python3 -m unittest discover -s scripts/nixos-lab -v
          touch "$out"
        '';

        update-preparation =
          pkgsStable.runCommand "update-preparation-tests"
            {
              nativeBuildInputs = [ pkgsStable.git ];
              TEST_SYSTEM = pkgsStable.runCommand "nixos-system-update-test" { } ''mkdir "$out"'';
            }
            ''
              cp ${./scripts/updates/prepare.py} prepare.py
              cp ${./scripts/updates/test_prepare.py} test_prepare.py
              ${pkgsStable.python3}/bin/python3 test_prepare.py
              touch "$out"
            '';

        hyprland-lab = pkgsUnstable.runCommand "hyprland-lab-tests" { } ''
          cp ${./scripts/hyprland-lab/lab.py} lab.py
          cp ${./scripts/hyprland-lab/test_lab.py} test_lab.py
          ${pkgsUnstable.python3}/bin/python3 -m unittest -v
          touch "$out"
        '';

      };

      nixosConfigurations = {

        laptop = mkHost {
          hostName = "laptop";
          nixpkgsInput = nixpkgsUnstable;
          extraModules = [ inputs.home-manager.nixosModules.home-manager ];
        };

        vm = mkHost {
          hostName = "vm";
          nixpkgsInput = nixpkgsUnstable;
          extraModules = [ home-manager.nixosModules.home-manager ];
        };

        hyprland-lab = mkHost {
          hostName = "vm";
          nixpkgsInput = nixpkgsUnstable;
          extraModules = [
            home-manager.nixosModules.home-manager
            ./hosts/vm/lab.nix
          ];
        };

        desktop = mkHost {
          hostName = "desktop";
          nixpkgsInput = nixpkgsUnstable;
          extraModules = [
            home-manager.nixosModules.home-manager
            inputs.lanzaboote.nixosModules.lanzaboote
          ];
        };

      };

    };

}
