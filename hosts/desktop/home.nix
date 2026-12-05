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

  gtk.enable = true;
  home.pointerCursor = {
    enable = true;
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
    gtk.enable = true;
  };

  desktop.hyprland = {
    enable = true;
    noctalia = {
      enable = true;
      ddcutil = true;
    };
    wallpaper = "${import ../../wallpapers/ice-kingdom.nix { inherit pkgs; }}";
  };
  # Identify displays by model so connector enumeration does not swap the layout.
  wayland.windowManager.hyprland.settings = {
    config.cursor.enable_hyprcursor = false;
    monitor = [
      {
        output = "desc:LG Electronics 27GL850";
        mode = "preferred";
        position = "0x0";
        scale = 1;
      }
      {
        output = "desc:Microstep MPG271QX OLED";
        mode = "preferred";
        position = "2560x0";
        scale = 1;
      }
      {
        output = "";
        mode = "preferred";
        position = "auto";
        scale = "auto";
      }
    ];
    workspace_rule = lib.genList (n: {
      workspace = toString (n + 1);
      monitor = "desc:LG Electronics 27GL850";
      default = n == 0;
    }) 10;
    bind =
      map
        (binding: {
          _args = [
            binding.key
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(${lib.generators.toLua { } binding.command})")
          ];
        })
        [
          {
            key = "CTRL + ALT + T";
            command = "kitty";
          }
          {
            key = "SUPER + B";
            command = "firefox";
          }
          {
            key = "SUPER + SHIFT + D";
            command = "voxtype record toggle";
          }
        ];
    on = [
      {
        _args = [
          "hyprland.start"
          (lib.generators.mkLuaInline ''
            function()
              hl.dispatch(hl.dsp.focus({ monitor = "desc:LG Electronics 27GL850" }))
            end
          '')
        ];
      }
    ];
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
  wayland.windowManager.hyprland.settings.config.general = {
    border_size = lib.mkForce 4;
    col.active_border = lib.mkForce "rgb(ffc857)";
    col.inactive_border = lib.mkForce "rgb(71869f)";
  };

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
