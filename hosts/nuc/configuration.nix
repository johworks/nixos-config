{
  config,
  pkgs,
  pkgsUnstable,
  inputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/common/base.nix
    ../../modules/nixos/common/maintenance.nix
    ../../modules/nixos/beads-dolt.nix
    ../../modules/nixos/signal-updates
    ./router-hardware.nix
    ./router-networking.nix
    ./router-monitoring.nix
    ./router-users.nix
    ./private-services.nix
    ../../modules/nixos/vaultwarden/vaultwarden.nix
    ../../modules/nixos/blog-static.nix
    ../../modules/nixos/ddns/ddns.nix
    ../../modules/nixos/ax1450
    ../../modules/nixos/esphome.nix
    ../../modules/nixos/stremio/stremio.nix
    ../../modules/nixos/matrix/matrix.nix
    ../../modules/nixos/matrix-rtc/matrix-rtc.nix
    ../../modules/nixos/qos.nix
  ];

  nix.settings = {
    download-buffer-size = 100 * 1024 * 1024;
    max-jobs = "auto";
    cores = 0;
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelParams = [ "pcie_aspm=off" ];

  # Keep more rollback history on the NUC than on workstation-style systems.
  nix.gc.options = "--delete-older-than 90d";

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };

  sops.defaultSopsFile = ./secrets/secrets.yaml;
  sops.defaultSopsFormat = "yaml";
  sops.age.keyFile = "/home/john/.config/sops/age/keys.txt";

  environment.systemPackages = with pkgs; [
    vim
    wget
    pciutils
    ethtool
    dig
    wireguard-tools
    openssl
    kitty.terminfo # Recognize Kitty terminals in SSH sessions.
  ];

  environment.variables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  # Keep D-Bus stable during the router's 26.05 upgrade; adopt broker separately.
  services.dbus.implementation = "dbus";

  services.beadsDolt.enable = true;

  services.signalUpdates.enable = true;

  security.acme = {
    acceptTerms = true;
    defaults.email = "httpscertificatenoti.online935@passinbox.com";
  };

  # Unmatched names must not fall back to the first public site.
  services.nginx.virtualHosts."default" = {
    default = true;
    serverName = "_";
    rejectSSL = true;
    extraConfig = "return 444;";
  };

  services.ax1450 = {
    enable = true;
    metrics.enable = true;
    wifi = {
      hidden = false;
      wps = false;
      smartConnect = true;
      radios = {
        "2g" = {
          enable = true;
          channel = "auto";
          channelWidth = "auto";
          transmitPower = "high";
          clientIsolation = false;
        };
        "5g" = {
          enable = true;
          channel = 157;
          channelWidth = "auto";
          transmitPower = "high";
          clientIsolation = false;
        };
      };
    };
  };

  system.stateVersion = "25.05";

}
