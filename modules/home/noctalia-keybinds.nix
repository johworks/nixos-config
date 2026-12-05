{
  config,
  lib,
  pkgs,
  ...
}:
let
  noctalia = "${lib.getExe pkgs.noctalia} msg";
  jq = lib.getExe pkgs.jq;
  lua = lib.generators.toLua { };
  bindWith = key: description: dispatcher: options: {
    _args = [
      key
      (lib.generators.mkLuaInline dispatcher)
      (options // { inherit description; })
    ];
  };
  bind =
    key: description: dispatcher:
    bindWith key description dispatcher { };
  exec = command: "hl.dsp.exec_cmd(${lua command})";

  showBindings = pkgs.writeShellScript "show-desktop-keybindings" ''
    hyprctl binds -j | ${jq} -r '
      def chord:
        .modmask as $mask
        | [[64,"Super"], [1,"Shift"], [4,"Ctrl"], [8,"Alt"]]
        | map(select(($mask / .[0] | floor) % 2 == 1) | .[1]);
      .[] | select((.description // "") != "")
      | ((chord + [.key | if . == "Alt_R" then "Right Alt" else . end]) | join(" + "))
        + "    " + .description
    ' | ${lib.getExe pkgs.noctalia} dmenu -p 'Keyboard shortcuts' >/dev/null
  '';

  switchAudioOutput = pkgs.writeShellScript "switch-desktop-audio-output" ''
    current=$(wpctl inspect @DEFAULT_AUDIO_SINK@ | ${lib.getExe pkgs.gawk} 'NR == 1 {sub(/,$/, "", $2); print $2}')
    next=$(pw-dump | ${jq} -er --arg current "$current" '
      [.[] | select(.info.props["media.class"] == "Audio/Sink") | .id] | sort
      | (map(select(. > ($current | tonumber? // 0))) | first) // first
    ') || exit 1
    exec wpctl set-default "$next"
  '';

  screenshotMenu = pkgs.writeShellScript "screenshot-menu" ''
    selection=$(printf '%s\n' Region Window Fullscreen | ${lib.getExe pkgs.noctalia} dmenu -p Screenshot) || exit 0
    case "$selection" in
      Region) exec ${noctalia} screenshot-region ;;
      Window) exec ${noctalia} screenshot-window ;;
      Fullscreen) exec ${noctalia} screenshot-fullscreen ;;
    esac
  '';

in
lib.mkIf config.desktop.hyprland.noctalia.enable {
  home.packages = with pkgs; [
    btop
    hyprpicker
    tmux
  ];
  wayland.windowManager.hyprland = {
    extraLuaFiles."noctalia-actions.lua".content = builtins.readFile ./noctalia-actions.lua;
    settings.bind = [
      (bind "SUPER + Space" "Launcher" (exec "${noctalia} panel-toggle launcher"))
      (bind "SUPER + ALT + Space" "Apps" (exec "${noctalia} panel-toggle launcher"))
      (bind "SUPER + Return" "Terminal" (exec "${config.desktop.hyprland.terminal}"))
      (bind "SUPER + ALT + Return" "Tmux" (
        exec "${config.desktop.hyprland.terminal} -e ${lib.getExe pkgs.tmux} new-session -A -s main"
      ))
      (bind "SUPER + SHIFT + Return" "Browser" (exec "firefox"))
      (bind "SUPER + SHIFT + B" "Browser" (exec "firefox"))
      (bind "SUPER + SHIFT + ALT + B" "Private browser" (exec "firefox --private-window"))
      (bind "SUPER + SHIFT + F" "File manager" (exec "${config.desktop.hyprland.fileManager}"))
      (bind "SUPER + SHIFT + N" "Editor" (exec "${config.desktop.hyprland.terminal} -e nvim"))
      (bind "SUPER + SHIFT + Q" "Calculator" (exec "${noctalia} panel-toggle launcher /calc"))
      (bind "SUPER + SHIFT + T" "Activity" (
        exec "${config.desktop.hyprland.terminal} -e ${lib.getExe pkgs.btop}"
      ))
      (bind "SUPER + K" "Keybindings" (exec "${showBindings}"))
      (bind "SUPER + Escape" "System menu" (exec "${noctalia} panel-toggle session"))
      (bind "SUPER + CTRL + L" "Lock system" (exec "${noctalia} session lock"))
      (bind "SUPER + SHIFT + Space" "Toggle top bar" (exec "${noctalia} bar-toggle"))
      (bind "SUPER + CTRL + Space" "Background switcher" (exec "${noctalia} panel-toggle wallpaper"))
      (bind "SUPER + CTRL + W" "Background switcher" (exec "${noctalia} panel-toggle wallpaper"))
      (bind "SUPER + CTRL + T" "Theme settings" (exec "${noctalia} settings-toggle theme"))
      (bind "SUPER + CTRL + SHIFT + Space" "Theme settings" (exec "${noctalia} settings-toggle theme"))
      (bind "SUPER + CTRL + O" "Shell settings" (exec "${noctalia} settings-toggle"))
      (bind "SUPER + CTRL + H" "Hardware controls" (exec "${noctalia} panel-toggle control-center"))
      (bind "SUPER + CTRL + A" "Audio" (exec "${noctalia} panel-toggle control-center audio"))
      (bind "SUPER + CTRL + B" "Bluetooth" (exec "${noctalia} panel-toggle control-center bluetooth"))
      (bind "SUPER + CTRL + D" "Display" (exec "${noctalia} panel-toggle omerfuyar/screen-control:panel"))
      (bind "SUPER + CTRL + N" "Network" (exec "${noctalia} panel-toggle control-center network"))
      (bind "SUPER + CTRL + P" "Power" (exec "${noctalia} panel-toggle control-center power"))
      (bind "SUPER + CTRL + ALT + D" "Calendar" (exec "${noctalia} panel-toggle control-center calendar"))
      (bind "SUPER + CTRL + SHIFT + A" "Subscription usage" (
        exec "${noctalia} panel-toggle ayagmar/headroom:panel"
      ))
      (bind "SUPER + SHIFT + L" "Toggle Night Light schedule" (exec "${noctalia} nightlight-toggle"))
      (bind "SUPER + slash" "Monitor scaling up" "noctalia_actions.change_monitor_scale(true)")
      (bind "SUPER + ALT + slash" "Monitor scaling down" "noctalia_actions.change_monitor_scale(false)")
      (bind "SUPER + W" "Close window" "hl.dsp.window.close()")
      (bind "SUPER + Q" "Close window" "hl.dsp.window.close()")
      (bind "CTRL + ALT + Delete" "Close all windows" "noctalia_actions.close_windows")
      (bind "SUPER + F" "Full screen" ''hl.dsp.window.fullscreen({ mode = "fullscreen" })'')
      (bind "SUPER + ALT + F" "Full width" ''hl.dsp.window.fullscreen({ mode = "maximized" })'')
      (bind "SUPER + CTRL + F" "Tiled full screen" "noctalia_actions.tiled_fullscreen")
      (bind "SUPER + T" "Toggle window floating/tiling" ''hl.dsp.window.float({ action = "toggle" })'')
      (bind "SUPER + J" "Toggle window split" ''hl.dsp.layout("togglesplit")'')
      (bind "SUPER + P" "Pseudo window" "hl.dsp.window.pseudo()")
      (bind "SUPER + O" "Pop window out" "noctalia_actions.pop_window")
      (bind "SUPER + L" "Cycle tiled workspace layout" "noctalia_actions.cycle_layout")
      (bind "SUPER + ALT + L" "Cycle tiled workspace layout back" "noctalia_actions.cycle_layout")
      (bind "SUPER + Tab" "Next workspace" ''hl.dsp.focus({ workspace = "m+1" })'')
      (bind "SUPER + SHIFT + Tab" "Previous workspace" ''hl.dsp.focus({ workspace = "m-1" })'')
      (bind "SUPER + CTRL + Tab" "Former workspace"
        ''hl.dsp.focus({ workspace = "previous_per_monitor" })''
      )
      (bind "SUPER + mouse_down" "Scroll workspace forward" ''hl.dsp.focus({ workspace = "m+1" })'')
      (bind "SUPER + mouse_up" "Scroll workspace backward" ''hl.dsp.focus({ workspace = "m-1" })'')
      (bind "ALT + Tab" "Focus next window" "noctalia_actions.cycle_windows(true)")
      (bind "ALT + SHIFT + Tab" "Focus previous window" "noctalia_actions.cycle_windows(false)")
      (bind "CTRL + ALT + Tab" "Focus next monitor" ''hl.dsp.focus({ monitor = "+1" })'')
      (bind "CTRL + ALT + SHIFT + Tab" "Focus previous monitor" ''hl.dsp.focus({ monitor = "-1" })'')
      (bind "SUPER + S" "Toggle scratchpad" ''hl.dsp.workspace.toggle_special("scratchpad")'')
      (bind "SUPER + ALT + S" "Move window to scratchpad"
        ''hl.dsp.window.move({ workspace = "special:scratchpad", follow = false })''
      )
      (bind "SUPER + grave" "Toggle Quake console" ''hl.dsp.workspace.toggle_special("qconsole")'')
      (bind "SUPER + SHIFT + grave" "Move window to Quake console"
        ''hl.dsp.window.move({ workspace = "special:qconsole", follow = false })''
      )
      (bind "SUPER + G" "Toggle window grouping" "hl.dsp.group.toggle()")
      (bind "SUPER + ALT + G" "Move window out of group" "hl.dsp.window.move({ out_of_group = true })")
      (bind "SUPER + ALT + Tab" "Next window in group" "hl.dsp.group.next()")
      (bind "SUPER + ALT + SHIFT + Tab" "Previous window in group" "hl.dsp.group.prev()")
      (bind "SUPER + CTRL + left" "Previous window in group" "hl.dsp.group.prev()")
      (bind "SUPER + CTRL + right" "Next window in group" "hl.dsp.group.next()")
      (bind "SUPER + ALT + mouse_down" "Next window in group" "hl.dsp.group.next()")
      (bind "SUPER + ALT + mouse_up" "Previous window in group" "hl.dsp.group.prev()")
      (bind "SUPER + A" "Select all" ''noctalia_actions.clipboard("a")'')
      (bind "SUPER + C" "Universal copy" ''noctalia_actions.clipboard("c")'')
      (bind "SUPER + V" "Universal paste" ''noctalia_actions.clipboard("v")'')
      (bind "SUPER + X" "Universal cut" ''noctalia_actions.clipboard("x")'')
      (bind "SUPER + CTRL + V" "Clipboard manager" (exec "${noctalia} panel-toggle clipboard"))
      (bind "SUPER + CTRL + E" "Emojis" (exec "${noctalia} panel-toggle launcher /emo"))
      (bind "Print" "Screenshot" (exec "${noctalia} screenshot-region"))
      (bind "SUPER + CTRL + C" "Capture menu" (exec "${screenshotMenu}"))
      (bind "SUPER + CTRL + ALT + C" "Screenshot" (exec "${noctalia} screenshot-region"))
      (bind "SUPER + Print" "Color picker" (exec "${lib.getExe pkgs.hyprpicker} -a"))
      (bind "SUPER + comma" "Invoke latest notification" (exec "${noctalia} notification-invoke-latest"))
      (bind "SUPER + SHIFT + comma" "Dismiss all notifications" (
        exec "${noctalia} notification-clear-active"
      ))
      (bind "SUPER + CTRL + comma" "Notifications" (
        exec "${noctalia} panel-toggle control-center notifications"
      ))
      (bind "SUPER + SHIFT + ALT + comma" "Notification history" (
        exec "${noctalia} panel-toggle control-center notifications"
      ))
      (bind "SUPER + CTRL + ALT + comma" "Toggle Do Not Disturb" (
        exec "${noctalia} notification-dnd-toggle"
      ))
      (bind "SUPER + I" "Switch input language" (exec "${noctalia} keyboard-layout-cycle"))
      (bind "SUPER + SHIFT + I" "Switch input language back" (exec "hyprctl switchxkblayout all prev"))
      (bindWith "XF86AudioRaiseVolume" "Volume up" (exec "${noctalia} volume-up") {
        locked = true;
        repeating = true;
      })
      (bindWith "XF86AudioLowerVolume" "Volume down" (exec "${noctalia} volume-down") {
        locked = true;
        repeating = true;
      })
      (bindWith "ALT + XF86AudioRaiseVolume" "Volume up one percent" (exec "${noctalia} volume-up 1%") {
        locked = true;
        repeating = true;
      })
      (bindWith "ALT + XF86AudioLowerVolume" "Volume down one percent" (exec "${noctalia} volume-down 1%")
        {
          locked = true;
          repeating = true;
        }
      )
      (bindWith "XF86MonBrightnessUp" "Brightness up"
        (exec "${noctalia} plugin omerfuyar/screen-control:service all up")
        {
          locked = true;
          repeating = true;
        }
      )
      (bindWith "XF86MonBrightnessDown" "Brightness down"
        (exec "${noctalia} plugin omerfuyar/screen-control:service all down")
        {
          locked = true;
          repeating = true;
        }
      )
      (bindWith "ALT + XF86MonBrightnessUp" "Brightness up one percent"
        (exec "${noctalia} plugin omerfuyar/screen-control:service all up 1")
        {
          locked = true;
          repeating = true;
        }
      )
      (bindWith "ALT + XF86MonBrightnessDown" "Brightness down one percent"
        (exec "${noctalia} plugin omerfuyar/screen-control:service all down 1")
        {
          locked = true;
          repeating = true;
        }
      )
      (bindWith "SHIFT + XF86MonBrightnessUp" "Brightness maximum"
        (exec "${noctalia} plugin omerfuyar/screen-control:service all up 100")
        {
          locked = true;
          repeating = true;
        }
      )
      (bindWith "SHIFT + XF86MonBrightnessDown" "Brightness minimum"
        (exec "${noctalia} plugin omerfuyar/screen-control:service all down 100")
        {
          locked = true;
          repeating = true;
        }
      )
      (bindWith "XF86AudioMute" "Mute" (exec "${noctalia} volume-mute") { locked = true; })
      (bindWith "XF86AudioMicMute" "Mute microphone" (exec "${noctalia} mic-mute") { locked = true; })
      (bindWith "SHIFT + XF86AudioMute" "Switch audio output" (exec "${switchAudioOutput}") {
        locked = true;
      })
      (bindWith "XF86AudioNext" "Next track" (exec "${noctalia} media next") { locked = true; })
      (bindWith "XF86AudioPrev" "Previous track" (exec "${noctalia} media previous") { locked = true; })
      (bindWith "XF86AudioPlay" "Play or pause" (exec "${noctalia} media toggle") { locked = true; })
      (bindWith "XF86AudioPause" "Play or pause" (exec "${noctalia} media toggle") { locked = true; })
      (bindWith "ALT + XF86AudioPlay" "Next track" (exec "${noctalia} media next") { locked = true; })
      (bindWith "ALT + SHIFT + XF86AudioPlay" "Previous track" (exec "${noctalia} media previous") {
        locked = true;
      })
      (bindWith "SHIFT + XF86AudioPlay" "Switch media source" (exec "${noctalia} media next-player") {
        locked = true;
      })
      (bindWith "SHIFT + XF86AudioPause" "Switch media source" (exec "${noctalia} media next-player") {
        locked = true;
      })
      (bindWith "XF86Calculator" "Calculator" (exec "${noctalia} panel-toggle launcher /calc") {
        locked = true;
      })
      (bindWith "XF86PowerOff" "Power menu" (exec "${noctalia} panel-toggle session") { locked = true; })
      (bindWith "SUPER + mouse:272" "Move window" "hl.dsp.window.drag()" { mouse = true; })
      (bindWith "SUPER + mouse:273" "Resize window" "hl.dsp.window.resize()" { mouse = true; })
    ]
    ++ lib.concatMap (
      number:
      let
        workspace = toString number;
        key = toString (lib.mod number 10);
      in
      [
        (bind "SUPER + ${key}" "Switch to workspace ${workspace}"
          "hl.dsp.focus({ workspace = ${lua workspace} })"
        )
        (bind "SUPER + SHIFT + ${key}" "Move window to workspace ${workspace}"
          "hl.dsp.window.move({ workspace = ${lua workspace}, follow = true })"
        )
        (bind "SUPER + SHIFT + ALT + ${key}" "Move window silently to workspace ${workspace}"
          "hl.dsp.window.move({ workspace = ${lua workspace}, follow = false })"
        )
      ]
    ) (lib.range 1 10)
    ++ lib.concatLists (
      lib.mapAttrsToList
        (key: direction: [
          (bind "SUPER + ${key}" "Focus ${key}" "hl.dsp.focus({ direction = ${lua direction} })")
          (bind "SUPER + SHIFT + ${key}" "Swap window ${key}"
            "hl.dsp.window.swap({ direction = ${lua direction} })"
          )
          (bind "SUPER + ALT + ${key}" "Move window into group ${key}"
            "hl.dsp.window.move({ into_group = ${lua direction} })"
          )
          (bind "SUPER + SHIFT + ALT + ${key}" "Move workspace to monitor ${key}"
            "hl.dsp.workspace.move({ monitor = ${lua direction} })"
          )
          (bind "SUPER + SHIFT + CTRL + ${key}" "Move window to monitor ${key}"
            "hl.dsp.window.move({ monitor = ${lua direction} })"
          )
        ])
        {
          left = "l";
          right = "r";
          up = "u";
          down = "d";
        }
    )
    ++ lib.concatLists (
      lib.mapAttrsToList
        (modifier: pixels: [
          (bind "SUPER${modifier} + minus" "Expand window left"
            "hl.dsp.window.resize({ x = -${toString pixels}, y = 0, relative = true })"
          )
          (bind "SUPER${modifier} + equal" "Shrink window left"
            "hl.dsp.window.resize({ x = ${toString pixels}, y = 0, relative = true })"
          )
          (bind "SUPER + SHIFT${modifier} + minus" "Shrink window up"
            "hl.dsp.window.resize({ x = 0, y = -${toString pixels}, relative = true })"
          )
          (bind "SUPER + SHIFT${modifier} + equal" "Expand window down"
            "hl.dsp.window.resize({ x = 0, y = ${toString pixels}, relative = true })"
          )
        ])
        {
          "" = 100;
          " + ALT" = 25;
          " + CTRL" = 300;
        }
    )
    ++ map (
      index:
      bind "SUPER + ALT + ${toString index}" "Switch to group window ${toString index}"
        "hl.dsp.group.active({ index = ${toString index} })"
    ) (lib.range 1 5);
  };
}
