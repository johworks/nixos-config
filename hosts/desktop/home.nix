{
  config,
  pkgs,
  inputs,
  osConfig,
  lib,
  ...
}:

let
  opencode = inputs.nixpkgsOpencode.legacyPackages.${pkgs.stdenv.hostPlatform.system}.opencode;
in
{
  imports = [
    ../../modules/home/profiles/base.nix
    ../../modules/home/profiles/desktop.nix
    ../../modules/home/profiles/wayland.nix
    ../../modules/home/codex/playwright.nix
    ../../modules/home/codex/vm-lab.nix
    ../../modules/home/update-preparation.nix
    ../../modules/home/firefox.nix
    ../../modules/home/git.nix
    ../../modules/home/ssh.nix
    ./voxtype.nix
    (inputs.shared-nvim + "/home-manager/nvim.nix")
  ];

  services.nixosUpdatePreparation.enable = true;
  # The shared schedule requests the NUC, whose private flake is not yet supported.
  services.nixosUpdatePreparation.schedule = false;

  programs.kitty = {
    enable = true;
    settings.window_padding_width = 8;
  };

  desktop.hyprland = {
    enable = true;
    wallpaper = "${import ../../wallpapers/ice-kingdom.nix { inherit pkgs; }}";
  };
  # Identify displays by model so connector enumeration does not swap the layout.
  wayland.windowManager.hyprland.settings = {
    monitor = lib.mkForce [
      "desc:LG Electronics 27GL850,preferred,0x0,1"
      "desc:Microstep MPG271QX OLED,preferred,2560x0,1"
      ",preferred,auto,auto"
    ];
    workspace = lib.genList (
      n:
      "${toString (n + 1)},monitor:desc:LG Electronics 27GL850${
        lib.optionalString (n == 0) ",default:true"
      }"
    ) 10;
    exec-once = [ "hyprctl dispatch focusmonitor 'desc:LG Electronics 27GL850'" ];
  };
  theme = {
    name = "ice-kingdom";
    colors = {
      background = "#0b2035";
      surface = "#15354d";
      surfaceAlt = "#28536b";
      foreground = "#e2f8fa";
      muted = "#9cc5d2";
      accent = "#91e0e9";
      accentAlt = "#b4d9f1";
      alert = "#ff9c9c";
    };
  };
  programs.hyprlock.enable = true;
  systemd.user.services.waybar = {
    Unit.PartOf = lib.mkForce [ "hyprland-session.target" ];
    Install.WantedBy = lib.mkForce [ "hyprland-session.target" ];
  };
  wayland.windowManager.hyprland.settings.general = {
    border_size = lib.mkForce 4;
    "col.active_border" = lib.mkForce "rgb(ffc857)";
    "col.inactive_border" = lib.mkForce "rgb(71869f)";
  };
  wayland.windowManager.hyprland.settings.bind = [
    "CTRL ALT, T, exec, kitty"
    "SUPER, B, exec, firefox"
    "SUPER SHIFT, D, exec, voxtype record toggle"
    "SUPER, L, exec, hyprlock"
    "SUPER ALT, S, exec, systemctl sleep"
  ];

  home.packages = [
    opencode
    (pkgs.callPackage ./learnharness.nix { })
    pkgs.kdePackages.elisa
  ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "application/vnd.apple.mpegurl" = [ "vlc.desktop" ];
      "audio/x-mpegurl" = [ "vlc.desktop" ];
      "x-scheme-handler/grokbot" = [ "grok-bot.desktop" ];
      "x-scheme-handler/sand" = [ "grok-bot.desktop" ];
    };
  };
  xdg.configFile."mimeapps.list".force = true;

  # Preserve host keys learned by SSH instead of replacing them with the shared list.
  home.file.".ssh/known_hosts".enable = false;

  home.file."${config.xdg.userDirs.desktop}/steam.desktop" = {
    source = "${osConfig.programs.steam.package}/share/applications/steam.desktop";
    executable = true;
  };

  home.stateVersion = "25.11";
}
