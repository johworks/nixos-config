{
  config,
  lib,
  pkgs,
  ...
}:
let
  communityPlugins = pkgs.fetchFromGitHub {
    owner = "noctalia-dev";
    repo = "community-plugins";
    rev = "875b56073155f2c858d394210228cffca855f744";
    hash = "sha256-DVmwaWXecrkwGdfDLpTPko/fnYC/xvYrOz4XRkcFVF4=";
  };
  plugins = pkgs.runCommand "noctalia-trial-plugins" { } ''
    mkdir "$out"
    cp -r ${communityPlugins}/headroom ${communityPlugins}/screen-control "$out/"
  '';

  cfg = config.desktop.hyprland;
  inherit (config.theme) colors name;
  toml = pkgs.formats.toml { };
  terminalColors = {
    black = colors.background;
    red = colors.alert;
    green = "#8fcd9b";
    yellow = "#e4c47a";
    blue = colors.accentAlt;
    magenta = "#c5b4ed";
    cyan = colors.accent;
    white = colors.muted;
  };
in
{
  imports = [ ./noctalia-keybinds.nix ];

  options.desktop.hyprland.noctalia = {
    enable = lib.mkEnableOption "Noctalia shell on Hyprland";
    ddcutil = lib.mkEnableOption "hardware brightness control for external monitors";
  };

  config = lib.mkIf cfg.noctalia.enable {
    desktop.waybar.enable = lib.mkForce false;
    services.dunst.enable = lib.mkForce false;
    desktop.hyprland.extraExecOnce = [ (lib.getExe pkgs.noctalia) ];
    home.packages = [
      pkgs.noctalia
      pkgs.hyprsunset
    ]
    ++ lib.optional cfg.noctalia.ddcutil pkgs.ddcutil;

    xdg.dataFile."noctalia/plugins/headroom".source = "${plugins}/headroom";
    xdg.dataFile."noctalia/plugins/screen-control".source = "${plugins}/screen-control";
    xdg.configFile."noctalia/palettes/${name}.json".text = builtins.toJSON {
      version = 2;
      dark = {
        primary = colors.accent;
        on_primary = colors.background;
        secondary = colors.accentAlt;
        on_secondary = colors.background;
        tertiary = colors.muted;
        on_tertiary = colors.background;
        error = colors.alert;
        on_error = colors.background;
        surface = colors.background;
        on_surface = colors.foreground;
        surface_container = colors.surface;
        on_surface_variant = colors.muted;
        outline_variant = colors.surfaceAlt;
        shadow = colors.background;
        hover = colors.surfaceAlt;
        on_hover = colors.foreground;

        # Noctalia requires terminal colors even for a palette used by the bar.
        terminal = {
          background = colors.background;
          foreground = colors.foreground;
          cursor = colors.accent;
          cursor_text = colors.background;
          selection_bg = colors.surfaceAlt;
          selection_fg = colors.foreground;
          normal = terminalColors;
          bright = terminalColors // {
            black = colors.surfaceAlt;
            white = colors.foreground;
          };
        };
      };
    };
    xdg.configFile."noctalia/config.toml".source = toml.generate "noctalia-config.toml" (
      {
        theme = {
          mode = "dark";
          source = "custom";
          custom_palette = name;
        };
        shell = {
          polkit_agent = true;
          setup_wizard_enabled = false;
        };
        bar.main = {
          position = "top";
          margin_ends = 16;
          start = [
            "launcher"
            "workspaces"
          ];
          center = [ "clock" ];
          end = [
            "network"
            "volume"
            "privacy"
            "omerfuyar/screen-control:widget"
            "ayagmar/headroom:usage"
            "control-center"
            "session"
          ];
        };
        plugins = {
          enabled = [
            "omerfuyar/screen-control"
            "ayagmar/headroom"
          ];
          auto_update = "none";
        };
      }
      // lib.optionalAttrs cfg.noctalia.ddcutil {
        brightness.enable_ddcutil = true;
      }
      // lib.optionalAttrs (cfg.wallpaper != null) {
        wallpaper.enabled = true;
        wallpaper.default.path = cfg.wallpaper;
      }
    );
  };
}
