{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.desktop.hyprland;
  colors = config.theme.colors;
  cursor = config.home.pointerCursor;
  fonts = config.theme.fonts;
  inherit (builtins) toString;
  inherit (lib)
    mkOption
    types
    ;

  luaInline = lib.generators.mkLuaInline;
  toLua = lib.generators.toLua { };
  bind = key: dispatcher: {
    _args = [
      key
      (luaInline dispatcher)
    ];
  };
  bindWith = key: dispatcher: options: {
    _args = [
      key
      (luaInline dispatcher)
      options
    ];
  };
  exec = command: "hl.dsp.exec_cmd(${toLua command})";

  hyprHex =
    color:
    if lib.hasPrefix "#" color then
      let
        body = lib.substring 1 ((lib.stringLength color) - 1) color;
      in
      "0xff${body}"
    else
      color;

  wallpaperStartup = pkgs.writeShellScript "hyprland-wallpaper" ''
    ${pkgs.awww}/bin/awww-daemon &
    # awww only applies the initial image to outputs present at the time.
    # Reapply it after Hyprland discovers a display later in the session.
    ${pkgs.socat}/bin/socat -u "UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" - |
      while IFS= read -r event; do
        case "$event" in
          monitoraddedv2\>\>*)
            sleep 1
            ${pkgs.awww}/bin/awww img ${
              lib.escapeShellArg (if cfg.wallpaper == null then "" else cfg.wallpaper)
            }
            ;;
        esac
      done &
    sleep 1
    ${pkgs.awww}/bin/awww img ${
      lib.escapeShellArg (if cfg.wallpaper == null then "" else cfg.wallpaper)
    }
  '';
in
{
  imports = [ ./noctalia.nix ];

  options.desktop.hyprland = {
    enable = lib.mkEnableOption "Hyprland window manager";

    wallpaper = mkOption {
      type = with types; nullOr str;
      default = null;
      description = "Wallpaper path for awww; null disables wallpaper management.";
    };

    terminal = mkOption {
      type = types.str;
      default = "kitty";
      description = "Command launched by $terminal in Hyprland bindings.";
    };

    fileManager = mkOption {
      type = types.str;
      default = "nautilus";
      description = "Command launched by $fileManager in Hyprland bindings.";
    };

    menu = mkOption {
      type = types.str;
      default = "wofi --show drun --allow-images";
      description = "Command launched by $menu in Hyprland bindings.";
    };

    extraEnv = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Extra environment entries appended to the Hyprland env list.";
    };

    extraExecOnce = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Additional exec-once commands.";
    };

    extraPackages = mkOption {
      type = types.listOf types.package;
      default = [ ];
      description = "Extra packages installed with the Hyprland profile.";
    };
  };

  config = lib.mkMerge [
    {
      desktop.hyprland.wallpaper = lib.mkDefault "${config.home.homeDirectory}/Pictures/Wallpapers/sunset-field.jpg";
    }

    (lib.mkIf cfg.enable {
      home.packages =
        with pkgs;
        [
          nautilus
          libnotify
          networkmanagerapplet
          brightnessctl
          awww
        ]
        ++ cfg.extraPackages;

      services.dunst = {
        enable = true;
        settings = {
          global = {
            frame_color = colors.accent;
            highlight = colors.accent;
            separator_height = 2;
            corner_radius = 6;
            font = "Noto Sans 11";
          };
          urgency_low = {
            background = colors.surface;
            foreground = colors.foreground;
          };
          urgency_normal = {
            background = colors.surfaceAlt;
            foreground = colors.foreground;
          };
          urgency_critical = {
            background = colors.surfaceAlt;
            foreground = colors.foreground;
            frame_color = colors.alert;
          };
        };
      };

      programs.kitty = {
        enable = true;
        font = {
          name = fonts.monospace;
          size = 12;
        };
        settings = {
          background = colors.background;
          foreground = colors.foreground;
          selection_background = colors.surfaceAlt;
          selection_foreground = colors.foreground;
          cursor = colors.accent;
          active_tab_background = colors.accent;
          active_tab_foreground = colors.background;
          inactive_tab_background = colors.surface;
          inactive_tab_foreground = colors.muted;
          color0 = colors.background;
          color8 = colors.surfaceAlt;
        };
      };

      programs.wofi = {
        enable = true;
        settings = {
          width = 420;
          height = 320;
          show = "drun";
          allow_images = true;
          prompt = "";
          hide_scroll = true;
          layer = "top";
        };
        style = ''
          * {
            font-family: ${fonts.sansSerif};
            font-size: ${toString fonts.size}px;
            color: ${colors.foreground};
          }

          window {
            background-color: ${colors.surface};
            border: 2px solid ${colors.accent};
            border-radius: 8px;
          }

          #input {
            background-color: ${colors.background};
            color: ${colors.foreground};
            border: none;
            padding: 10px;
          }

          #inner-box {
            padding: 4px;
          }

          #entry {
            padding: 6px;
            border-radius: 4px;
          }

          #entry:selected {
            background-color: ${colors.accent};
            color: ${colors.background};
          }
        '';
      };

      wayland.windowManager.hyprland = {
        enable = true;
        package = null;
        portalPackage = null;

        configType = "lua";

        settings = {
          monitor = lib.mkDefault [
            {
              output = "";
              mode = "preferred";
              position = "auto";
              scale = "auto";
            }
          ];

          env = map (entry: { _args = lib.splitString "," entry; }) (
            (
              if cursor.enable then
                [
                  "XCURSOR_THEME,${cursor.name}"
                  "XCURSOR_SIZE,${toString cursor.size}"
                ]
              else
                [
                  "XCURSOR_THEME,Bibata-Modern-Ice"
                  "XCURSOR_SIZE,24"
                  "HYPRCURSOR_THEME,Bibata-Modern-Ice"
                  "HYPRCURSOR_SIZE,24"
                ]
            )
            ++ cfg.extraEnv
          );

          config = {
            general = {
              gaps_in = 2;
              gaps_out = 10;
              border_size = 2;
              col = {
                active_border = hyprHex colors.accent;
                inactive_border = hyprHex colors.muted;
              };
              resize_on_border = false;
              allow_tearing = false;
              layout = "dwindle";
            };

            decoration = {
              rounding = 5;
              rounding_power = 2;
              active_opacity = 1.0;
              inactive_opacity = 1.0;

              shadow = {
                enabled = true;
                range = 4;
                render_power = 3;
                color = hyprHex colors.surfaceAlt;
              };

              blur = {
                enabled = true;
                size = 3;
                passes = 1;
                vibrancy = 0.17;
              };
            };

            animations.enabled = true;

            dwindle = {
              preserve_split = true;
            };

            master = {
              new_status = "master";
            };

            misc = {
              force_default_wallpaper = 1;
              disable_hyprland_logo = true;
            };

            input = {
              kb_layout = "us";
              kb_variant = "";
              kb_model = "";
              kb_options = "";
              kb_rules = "";

              follow_mouse = 1;
              sensitivity = 0;

              touchpad = {
                natural_scroll = true;
              };
            };
          };

          device = {
            name = "epic-mouse-v1";
            sensitivity = -0.5;
          };

          window_rule = [
            {
              match.class = ".*";
              suppress_event = "maximize";
            }
            {
              match = {
                class = "^$";
                title = "^$";
                xwayland = true;
                float = false;
                fullscreen = false;
                pin = false;
              };
              no_initial_focus = true;
            }
          ];

          on = [
            {
              _args = [
                "hyprland.start"
                (luaInline (
                  "function()
"
                  + lib.concatMapStrings (command: "  hl.exec_cmd(${toLua command})
") (
                    lib.optionals (!cfg.noctalia.enable) (
                      [ "${pkgs.networkmanagerapplet}/bin/nm-applet --indicator" ]
                      ++ lib.optional (cfg.wallpaper != null) "${wallpaperStartup}"
                    )
                    ++ cfg.extraExecOnce
                  )
                  + "end"
                ))
              ];
            }
          ];

          bind = lib.mkDefault [
            (bind "SUPER + Q" (exec cfg.terminal))
            (bind "SUPER + C" "hl.dsp.window.close()")
            (bind "SUPER + M" "hl.dsp.exit()")
            (bind "SUPER + E" (exec cfg.fileManager))
            (bind "SUPER + V" ''hl.dsp.window.float({ action = "toggle" })'')
            (bind "SUPER + R" (exec cfg.menu))
            (bind "SUPER + P" "hl.dsp.window.pseudo()")
            (bind "SUPER + J" ''hl.dsp.layout("togglesplit")'')
            (bind "SUPER + left" ''hl.dsp.focus({ direction = "l" })'')
            (bind "SUPER + right" ''hl.dsp.focus({ direction = "r" })'')
            (bind "SUPER + up" ''hl.dsp.focus({ direction = "u" })'')
            (bind "SUPER + down" ''hl.dsp.focus({ direction = "d" })'')
            (bind "SUPER + 1" ''hl.dsp.focus({ workspace = "1" })'')
            (bind "SUPER + 2" ''hl.dsp.focus({ workspace = "2" })'')
            (bind "SUPER + 3" ''hl.dsp.focus({ workspace = "3" })'')
            (bind "SUPER + 4" ''hl.dsp.focus({ workspace = "4" })'')
            (bind "SUPER + 5" ''hl.dsp.focus({ workspace = "5" })'')
            (bind "SUPER + 6" ''hl.dsp.focus({ workspace = "6" })'')
            (bind "SUPER + 7" ''hl.dsp.focus({ workspace = "7" })'')
            (bind "SUPER + 8" ''hl.dsp.focus({ workspace = "8" })'')
            (bind "SUPER + 9" ''hl.dsp.focus({ workspace = "9" })'')
            (bind "SUPER + 0" ''hl.dsp.focus({ workspace = "10" })'')
            (bind "SUPER + SHIFT + 1" ''hl.dsp.window.move({ workspace = "1", follow = true })'')
            (bind "SUPER + SHIFT + 2" ''hl.dsp.window.move({ workspace = "2", follow = true })'')
            (bind "SUPER + SHIFT + 3" ''hl.dsp.window.move({ workspace = "3", follow = true })'')
            (bind "SUPER + SHIFT + 4" ''hl.dsp.window.move({ workspace = "4", follow = true })'')
            (bind "SUPER + SHIFT + 5" ''hl.dsp.window.move({ workspace = "5", follow = true })'')
            (bind "SUPER + SHIFT + 6" ''hl.dsp.window.move({ workspace = "6", follow = true })'')
            (bind "SUPER + SHIFT + 7" ''hl.dsp.window.move({ workspace = "7", follow = true })'')
            (bind "SUPER + SHIFT + 8" ''hl.dsp.window.move({ workspace = "8", follow = true })'')
            (bind "SUPER + SHIFT + 9" ''hl.dsp.window.move({ workspace = "9", follow = true })'')
            (bind "SUPER + SHIFT + 0" ''hl.dsp.window.move({ workspace = "10", follow = true })'')
            (bind "SUPER + S" ''hl.dsp.workspace.toggle_special("magic")'')
            (bind "SUPER + SHIFT + S" ''hl.dsp.window.move({ workspace = "special:magic", follow = true })'')
            (bind "SUPER + mouse_down" ''hl.dsp.focus({ workspace = "e+1" })'')
            (bind "SUPER + mouse_up" ''hl.dsp.focus({ workspace = "e-1" })'')
            (bindWith "SUPER + mouse:272" "hl.dsp.window.drag()" { mouse = true; })
            (bindWith "SUPER + mouse:273" "hl.dsp.window.resize()" { mouse = true; })
            (bindWith "XF86AudioRaiseVolume" (exec "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+") {
              locked = true;
              repeating = true;
            })
            (bindWith "XF86AudioLowerVolume" (exec "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-") {
              locked = true;
              repeating = true;
            })
            (bindWith "XF86AudioMute" (exec "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") {
              locked = true;
              repeating = true;
            })
            (bindWith "XF86AudioMicMute" (exec "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle") {
              locked = true;
              repeating = true;
            })
            (bindWith "XF86MonBrightnessUp" (exec "brightnessctl -e4 -n2 set 5%+") {
              locked = true;
              repeating = true;
            })
            (bindWith "XF86MonBrightnessDown" (exec "brightnessctl -e4 -n2 set 5%-") {
              locked = true;
              repeating = true;
            })
            (bindWith "XF86AudioNext" (exec "playerctl next") { locked = true; })
            (bindWith "XF86AudioPause" (exec "playerctl play-pause") { locked = true; })
            (bindWith "XF86AudioPlay" (exec "playerctl play-pause") { locked = true; })
            (bindWith "XF86AudioPrev" (exec "playerctl previous") { locked = true; })
          ];
        };

        extraConfig = ''
          hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
          hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
          hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
          hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })
          hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

          hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
          hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
          hl.animation({ leaf = "windows", enabled = true, speed = 4.79, bezier = "easeOutQuint" })
          hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, bezier = "easeOutQuint", style = "popin 87%" })
          hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
          hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
          hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
          hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
          hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
          hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
          hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
          hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
          hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
          hl.animation({ leaf = "workspaces", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
          hl.animation({ leaf = "workspacesIn", enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
          hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
        '';
      };
    })
  ];
}
