{ lib, pkgs, ... }:
let
  # This lab exposes the host CPU's AVX2 instructions to the guest.
  package = pkgs.stdenvNoCC.mkDerivation {
    pname = "voxtype-avx2";
    version = "1.3.2";
    src = pkgs.fetchurl {
      url = "https://github.com/peteonrails/voxtype/releases/download/v1.3.2/voxtype-1.3.2-linux-x86_64-avx2";
      hash = "sha256-XwbUI2wB9DaT23tKfjgnZ32G2Zm4CAodJCdogzXmcCw=";
    };
    dontUnpack = true;
    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    buildInputs = [
      pkgs.alsa-lib
      pkgs.stdenv.cc.cc.lib
    ];
    installPhase = "install -Dm755 $src $out/bin/voxtype";
  };
  voxtype = lib.getExe' package "voxtype";
  model = pkgs.fetchurl {
    url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/fb5ed9369c26eaf08392504d8446da431e0fffb9/ggml-base.en.bin";
    hash = "sha256-oDd5yG3zMjB19eeWyyzlAp8A7Ihp7uP9+4l6/jbG0AI=";
  };
in
{
  home.packages = [ package ];
  xdg.configFile."voxtype/config.toml".text = ''
    state_file = "auto"

    [hotkey]
    enabled = false

    [whisper]
    model = "${model}"

    [vad]
    enabled = true
    backend = "energy"

    [output]
    mode = "type"

    [osd]
    enabled = false
  '';

  systemd.user.services.voxtype = {
    Unit = {
      Description = "Local voice dictation";
      After = [ "pipewire.service" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${voxtype} daemon";
      Environment = "PATH=${
        lib.makeBinPath [
          pkgs.wtype
          pkgs.wl-clipboard
          pkgs.which
          pkgs.coreutils
        ]
      }";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  imports = [ ../../modules/home/voxtype-keybinds.nix ];
  desktop.voxtype.command = voxtype;
}
