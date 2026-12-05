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
    ./hardware-configuration.nix
    ../../modules/nixos/common/base.nix
    ../../modules/nixos/common/maintenance.nix
    ../../modules/nixos/common/hyprland.nix
  ];

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = false;
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "john-laptop";

  networking.networkmanager.enable = true;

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
    gruvbox-sddm-theme
  ];

  home-manager = {
    extraSpecialArgs = { inherit inputs; };
    users = {
      "john" = import ./home.nix;
    };
    backupFileExtension = "backup";
  };

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
    settings.PermitRootLogin = "no";
  };

  system.stateVersion = "24.11";

}
