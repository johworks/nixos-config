{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  voxtype = pkgs.voxtype-vulkan;
  overlay = inputs.voxtype.packages.${pkgs.stdenv.hostPlatform.system}.osd-gtk4;
  model = pkgs.fetchurl {
    url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-large-v3-turbo.bin";
    hash = "sha256-H8cPd0046xaZk6w5Huo1fvR8iHV+9y7llDh5t+jivGk=";
  };
  settings =
    mode:
    pkgs.writeText "voxtype-${mode}.toml" ''
      state_file = "auto"

      [hotkey]
      enabled = false

      [whisper]
      model = "${model}"

      [output]
      mode = "${mode}"
      fallback_to_clipboard = true

      [audio.feedback]
      enabled = true

      [text.replacements]
      FBGA = "FPGA"
      Nook = "NUC"
      NexOS = "NixOS"
    '';
  start = pkgs.writeShellScript "start-desktop-voxtype" ''
    case ":''${XDG_CURRENT_DESKTOP:-}:" in
      *:Hyprland:*) config=${settings "type"} ;;
      *) config=${settings "clipboard"} ;;
    esac
    exec ${lib.getExe voxtype} --config "$config" daemon
  '';
in
{
  imports = [ ../../modules/home/voxtype-keybinds.nix ];
  desktop.voxtype.command = lib.getExe voxtype;
  home.packages = [ voxtype ];

  programs.plasma.hotkeys.commands.voxtype = {
    name = "Toggle voice dictation";
    key = "Meta+Shift+D";
    command = "${voxtype}/bin/voxtype record toggle";
  };

  systemd.user.services.voxtype = {
    Unit = {
      Description = "Local voice dictation";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        "pipewire.service"
      ];
    };
    Service = {
      ExecStart = toString start;
      # wl-copy invokes cat to read piped transcripts from Voxtype.
      Environment = "PATH=${
        pkgs.lib.makeBinPath [
          overlay
          pkgs.wtype
          pkgs.which
          pkgs.wl-clipboard
          pkgs.coreutils
        ]
      }";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
