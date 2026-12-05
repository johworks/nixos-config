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
  toml = pkgs.formats.toml { };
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
    xdg.configFile."noctalia/config.toml".source = toml.generate "noctalia-config.toml" (
      {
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
