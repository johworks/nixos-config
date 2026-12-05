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
    nixpkgsVaultwarden = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    # Keep OpenCode current without upgrading the desktop's other packages.
    nixpkgsOpencode = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgsUnstable";
    };

    home-managerStable = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgsStable";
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

    sops-nix = {
      url = "github:Mic92/sops-nix";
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
      home-managerStable,
      sops-nix,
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
          let
            desktop = builtins.head self.nixosConfigurations.desktop.config.system.replaceDependencies.replacements;
            nuc = builtins.head self.nixosConfigurations.nuc-without-household.config.system.replaceDependencies.replacements;
            test = ./modules/nixos/common/test_cacert.py;
          in
          pkgsStable.runCommand "certificate-filter-tests"
            {
              nativeBuildInputs = [
                pkgsStable.python3
                pkgsStable.openssl
              ];
            }
            ''
              python3 ${test} ${builtins.head desktop.newDependency.nativeBuildInputs}/bin/buildcatrust ${desktop.newDependency.src} ${desktop.newDependency}/etc/ssl/certs/ca-bundle.crt
              python3 ${test} ${builtins.head nuc.newDependency.nativeBuildInputs}/bin/buildcatrust ${nuc.newDependency.src} ${nuc.newDependency}/etc/ssl/certs/ca-bundle.crt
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

        signal-updates = pkgsStable.runCommand "signal-updates-tests" { } ''
          export SIGNAL_CLI=${pkgsUnstable.signal-cli}/bin/signal-cli
          cp ${./modules/nixos/signal-updates/client.py} client.py
          cp ${./modules/nixos/signal-updates/test_client.py} test_client.py
          ${pkgsStable.python3}/bin/python3 test_client.py
          export JAVAX_NET_SSL_TRUSTSTORE=${self.nixosConfigurations.nuc-without-household.config.system.build.signalUpdatesTrustStore}/cacerts
          # Test signal-cli's actual JVM, which can differ from the default JRE.
          signalJavaHome=$(${pkgsStable.gnused}/bin/sed -n "s/^export JAVA_HOME='\([^']*\)'$/\1/p" "$SIGNAL_CLI")
          test -x "$signalJavaHome/bin/java"
          "$signalJavaHome/bin/java" ${./modules/nixos/signal-updates/TestTrust.java} "$JAVAX_NET_SSL_TRUSTSTORE"
          touch "$out"
        '';

        ax1450-reconcile =
          pkgsStable.runCommand "ax1450-reconcile-tests"
            {
              nativeBuildInputs = [
                pkgsStable.python3
                pkgsStable.bash
              ];
            }
            ''
              export AX1450_TEST_SHELL=${pkgsStable.busybox}/bin/ash
              export AX1450_TEST_WRAPPER=${self.nixosConfigurations.nuc-without-household.config.system.build.ax1450-reconcile}/bin/ax1450-reconcile
              cp ${./modules/nixos/ax1450/reconcile-remote.sh} reconcile-remote.sh
              python3 ${./modules/nixos/ax1450/test_reconcile.py}
              touch "$out"
            '';

        ax1450-metrics =
          pkgsStable.runCommand "ax1450-metrics-tests" { nativeBuildInputs = [ pkgsStable.python3 ]; }
            ''
              cp ${./modules/nixos/ax1450/metrics.py} metrics.py
              cp ${./modules/nixos/ax1450/test_metrics.py} test_metrics.py
              python3 test_metrics.py
              touch "$out"
            '';
      };

      nixosConfigurations = {

        laptop = mkHost {
          hostName = "laptop";
          nixpkgsInput = nixpkgsUnstable;
          extraModules = [ inputs.home-manager.nixosModules.home-manager ];
        };

        # Production NUC is composed by the private household flake.
        nuc-without-household = mkHost {
          hostName = "nuc";
          nixpkgsInput = nixpkgsStable;
          extraModules = [
            home-managerStable.nixosModules.home-manager
            sops-nix.nixosModules.sops
          ];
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
