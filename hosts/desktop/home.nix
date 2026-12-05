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
    inputs.plasma-manager.homeModules.plasma-manager
    ../../modules/home/profiles/base.nix
    ../../modules/home/profiles/desktop.nix
    ../../modules/home/profiles/wayland.nix
    ../../modules/home/codex/playwright.nix
    ../../modules/home/codex/vm-lab.nix
    ../../modules/home/update-preparation.nix
    ../../modules/home/firefox.nix
    ../../modules/home/git.nix
    ../../modules/home/ssh.nix
    ./cellular-wallpaper.nix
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

  # Plasma remains available in SDDM while the new session is tested.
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

  programs.plasma = {
    enable = true;
    configFile.kdeglobals.General = {
      TerminalApplication = "kitty";
      TerminalService = "kitty.desktop";
    };
    # Set the count without replacing KWin's existing desktop IDs.
    configFile.kwinrc.Desktops.Number = 10;
    shortcuts = {
      "org.kde.konsole.desktop"._launch = [ ];
      "kitty.desktop"._launch = "Ctrl+Alt+T";
      kwin = {
        "Switch to Desktop 1" = [
          "Ctrl+F1"
          "Meta+1"
        ];
        "Switch to Desktop 2" = [
          "Ctrl+F2"
          "Meta+2"
        ];
        "Switch to Desktop 3" = [
          "Ctrl+F3"
          "Meta+3"
        ];
        "Switch to Desktop 4" = [
          "Ctrl+F4"
          "Meta+4"
        ];
        "Switch to Desktop 5" = "Meta+5";
        "Switch to Desktop 6" = "Meta+6";
        "Switch to Desktop 7" = "Meta+7";
        "Switch to Desktop 8" = "Meta+8";
        "Switch to Desktop 9" = "Meta+9";
        "Switch to Desktop 10" = "Meta+0";
        # KWin uses the shifted symbol for these shortcuts on the US layout.
        "Window to Desktop 1" = [ ];
        "Window to Desktop 2" = [ ];
        "Window to Desktop 3" = [ ];
        "Window to Desktop 4" = [ ];
        "Window to Desktop 5" = [ ];
        "Window to Desktop 6" = [ ];
        "Window to Desktop 7" = [ ];
        "Window to Desktop 8" = [ ];
        "Window to Desktop 9" = [ ];
        "Window to Desktop 10" = [ ];
        "Move and follow to desktop 1" = "Meta+!";
        "Move and follow to desktop 2" = "Meta+@";
        "Move and follow to desktop 3" = "Meta+#";
        "Move and follow to desktop 4" = "Meta+$";
        "Move and follow to desktop 5" = "Meta+%";
        "Move and follow to desktop 6" = "Meta+^";
        "Move and follow to desktop 7" = "Meta+&";
        "Move and follow to desktop 8" = "Meta+*";
        "Move and follow to desktop 9" = "Meta+(";
        "Move and follow to desktop 10" = "Meta+)";
        view_actual_size = [ ];
      };
      plasmashell = {
        "activate task manager entry 1" = [ ];
        "activate task manager entry 2" = [ ];
        "activate task manager entry 3" = [ ];
        "activate task manager entry 4" = [ ];
        "activate task manager entry 5" = [ ];
        "activate task manager entry 6" = [ ];
        "activate task manager entry 7" = [ ];
        "activate task manager entry 8" = [ ];
        "activate task manager entry 9" = [ ];
      };
    };
  };

  programs.plasma.configFile.kwinrc.Plugins.move-followEnabled = true;
  xdg.dataFile."kwin/scripts/move-follow".source = ./kwin-move-follow;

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
