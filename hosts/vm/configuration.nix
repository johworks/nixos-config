{
  config,
  pkgs,
  pkgsUnstable,
  inputs,
  ...
}:
let
  sddm-background = import ../../wallpapers/sunset-field.nix { inherit pkgs; };
in
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/common/base.nix
    ../../modules/nixos/common/maintenance.nix
    ../../modules/nixos/common/hyprland.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nixos-vm";

  networking.networkmanager.enable = true;

  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;

  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      theme = "catppuccin-mocha";
      package = pkgs.kdePackages.sddm;
    };
    defaultSession = "hyprland";
  };

  users.users.john = {
    isNormalUser = true;
    description = "john";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  environment.systemPackages = with pkgs; [
    vim
    wget
    pkgsUnstable.element-desktop

    home-manager

    spice-vdagent # resolution + clipboard
    xorg.xrandr # let x11 dynamically adjust res

    (catppuccin-sddm.override {
      flavor = "mocha";
      font = "Noto Sans";
      fontSize = "9";
      background = "${sddm-background}";
      loginBackground = true;
    })
  ];

  home-manager = {
    extraSpecialArgs = { inherit inputs; };
    users = {
      "john" = import ./home.nix;
    };
    backupFileExtension = "backup";
  };

  system.stateVersion = "25.05";

}
