{
  config,
  pkgs,
  inputs,
  lib,
  ...
}:
let
  gruvboxPlus = import ../../modules/home/gruvbox-plus.nix { inherit pkgs; };
in
{

  imports = [
    ../../modules/home/profiles/base.nix
    ../../modules/home/profiles/desktop.nix
    ../../modules/home/profiles/wayland.nix
    (inputs.shared-nvim + "/home-manager/nvim.nix")
    ../../modules/home/firefox.nix
    ../../modules/home/git.nix
    ../../modules/home/ssh.nix
  ];

  theme = {
    gtk.iconTheme = {
      package = gruvboxPlus;
      name = "GruvboxPlus";
    };
    fonts.size = 12;
  };

  desktop.hyprland = {
    enable = true;
    wallpaper = "${config.home.homeDirectory}/Pictures/Wallpapers/sunset-field.jpg";
  };

  desktop.waybar.enable = lib.mkDefault true;

  home.pointerCursor = {
    gtk.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 14;
  };

  gtk = {
    enable = true;
    theme = config.theme.gtk.theme;
    gtk4.theme = config.theme.gtk.theme;
    iconTheme = config.theme.gtk.iconTheme;
    font = {
      name = config.theme.fonts.sansSerif;
      size = config.theme.fonts.size;
    };
  };

  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
  };

  qt = {
    enable = true;
    platformTheme.name = config.theme.qt.platformTheme;
    style.name = config.theme.qt.style;
  };

  home.stateVersion = "25.05";

  home.packages = with pkgs; [
    kdePackages.breeze-icons # default used by gtk

    adwaita-qt
    qt6.qtwayland
    qt5.qtwayland

    # Compress videos before storage
    ffmpeg

    # Interact with iCloud photos
    icloudpd
    ripgrep

    libreoffice
  ];

  home.file."Pictures/Wallpapers/sunset-field.jpg".source = import ../../wallpapers/sunset-field.nix {
    inherit pkgs;
  };
}
