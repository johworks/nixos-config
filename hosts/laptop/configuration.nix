# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  pkgs,
  pkgsUnstable,
  inputs,
  ...
}:
let
  sddm-theme = "gruvbox-dark";
  inherit (config.home-manager.users.john.theme) colors fonts;
  sddm-background = import ../../wallpapers/sunset-field.nix { inherit pkgs; };
  gruvbox-sddm-theme =
    (pkgs.catppuccin-sddm.override {
      flavor = "mocha";
      accent = "mauve";
      font = fonts.sansSerif;
      fontSize = toString fonts.size;
      background = "${sddm-background}";
      loginBackground = true;
    }).overrideAttrs
      (old: {
        pname = "gruvbox-sddm";
        postInstall = (old.postInstall or "") + ''
          themeDir="$out/share/sddm/themes/${sddm-theme}"
          mv "$out/share/sddm/themes/catppuccin-mocha-mauve" "$themeDir"

          # The base theme embeds its palette in QML and SVG assets.
          find "$themeDir" \( -name '*.qml' -o -name '*.svg' \) -exec sed -i \
            -e 's/#1e1e2e/${colors.background}/gi' \
            -e 's/#181825/${colors.background}/gi' \
            -e 's/#11111b/${colors.background}/gi' \
            -e 's/#313244/${colors.surface}/gi' \
            -e 's/#45475a/${colors.surfaceAlt}/gi' \
            -e 's/#585b70/${colors.surface}/gi' \
            -e 's/#6c7086/${colors.accentAlt}/gi' \
            -e 's/#cdd6f4/${colors.foreground}/gi' \
            -e 's/#cba6f7/${colors.accent}/gi' \
            -e 's/#a6adc8/${colors.accentAlt}/gi' \
            -e 's/#f38ba8/${colors.alert}/gi' \
            -e 's/#f5e0dc/${colors.accent}/gi' {} +

          sed -i \
            -e '/^  placeholderText:/i\  placeholderTextColor: "${colors.muted}"' \
            -e '/^  placeholderText:/i\  selectedTextColor: "${colors.background}"' \
            "$themeDir/Components/"{User,Password}Field.qml

          substituteInPlace "$themeDir/metadata.desktop" \
            --replace-fail 'Name=Catppuccin Mocha mauve' 'Name=Gruvbox Dark' \
            --replace-fail 'Theme-Id=Catppuccin' 'Theme-Id=${sddm-theme}'
        '';
      });
in
{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../modules/nixos/common/base.nix
    ../../modules/nixos/common/maintenance.nix
    ../../modules/nixos/common/hyprland.nix
  ];

  virtualisation.podman = {
    enable = true;
    dockerCompat = true; # Optional: adds `docker` CLI alias
    defaultNetwork.settings.dns_enabled = false;
  };

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "john-laptop"; # Define your hostname.

  # Enable networking
  networking.networkmanager.enable = true;

  # Login graphically
  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      theme = sddm-theme;
      package = pkgs.kdePackages.sddm;
      extraPackages = [ gruvbox-sddm-theme ];
    };
    defaultSession = "hyprland";
  };

  services.pipewire.jack.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.john = {
    isNormalUser = true;
    description = "john";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim
    wget
    pkgsUnstable.element-desktop

    home-manager
    gruvbox-sddm-theme
  ];

  home-manager = {
    extraSpecialArgs = { inherit inputs; };
    users = {
      "john" = import ./home.nix;
    };
    # Let home-manger save existing configs as backup
    backupFileExtension = "backup";
  };

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true; # key only access (set to true rn though)
    settings.PermitRootLogin = "no";
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?

}
