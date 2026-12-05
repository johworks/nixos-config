{ config, lib, ... }:
let
  command = config.desktop.voxtype.command;
  lua = lib.generators.toLua { };
  bind = key: action: options: {
    _args = [
      key
      (lib.generators.mkLuaInline "hl.dsp.exec_cmd(${lua "${command} record ${action}"})")
      options
    ];
  };
in
{
  options.desktop.voxtype.command = lib.mkOption {
    type = lib.types.str;
    description = "Voxtype executable used by the Hyprland shortcuts.";
  };

  config.wayland.windowManager.hyprland.settings.bind = [
    (bind "ALT + Space" "toggle" { description = "Toggle dictation"; })
    (bind "ALT + Alt_R" "start" {
      description = "Hold to dictate";
      ignore_mods = true;
    })
    (bind "ALT + Alt_R" "stop" {
      description = "Release to transcribe";
      release = true;
      ignore_mods = true;
    })
  ];
}
