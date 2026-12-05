{
  config,
  lib,
  pkgs,
  ...
}:
let
  host = config.networking.hostName;
  rebuild = lib.getExe' config.system.build.nixos-rebuild "nixos-rebuild";
  activate = pkgs.writeShellApplication {
    name = "nixos-activate-approved";
    text = ''
      if [[ $# != 2 || ( $1 != test && $1 != switch ) ]]; then
        echo 'Usage: nixos-activate-approved <test|switch> <system-store-path>' >&2
        exit 2
      fi
      if [[ ! $2 =~ ^/nix/store/[0-9abcdfghijklmnpqrsvwxyz]{32}-nixos-system-${host}-[a-zA-Z0-9._+-]+$ ||
            ! -x "$2/bin/switch-to-configuration" ]]; then
        echo 'Expected a built NixOS system for ${host}.' >&2
        exit 2
      fi
      exec ${rebuild} "$1" --store-path "$2"
    '';
  };

  policy = pkgs.writeTextDir "share/polkit-1/actions/org.nixos.workstation.activate.policy" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <policyconfig>
      <action id="org.nixos.workstation.activate">
        <description>Activate a built NixOS configuration</description>
        <message>Authenticate to run $(command_line)</message>
        <defaults>
          <allow_any>no</allow_any>
          <allow_inactive>no</allow_inactive>
          <allow_active>auth_admin</allow_active>
        </defaults>
        <annotate key="org.freedesktop.policykit.exec.path">${lib.getExe activate}</annotate>
      </action>
    </policyconfig>
  '';

  approvedRebuild = pkgs.writeShellApplication {
    name = "nixos-rebuild-approved";
    runtimeInputs = [ pkgs.nix ];
    text = ''
      if [[ $# != 2 || ( $1 != test && $1 != switch ) || $2 == *'#'* ]]; then
        echo 'Usage: nixos-rebuild-approved <test|switch> <flake-directory-or-reference>' >&2
        exit 2
      fi

      build_dir=$(mktemp -d)
      trap 'rm -rf -- "$build_dir"' EXIT
      nix build --no-write-lock-file --out-link "$build_dir/system" -- \
        "$2#nixosConfigurations.${host}.config.system.build.toplevel"
      system=$(readlink -- "$build_dir/system")
      /run/wrappers/bin/pkexec --disable-internal-agent ${lib.getExe activate} "$1" "$system"
    '';
  };
in
{
  security.polkit = {
    enable = true;
    enablePkexecWrapper = true;
  };
  environment.systemPackages = [
    approvedRebuild
    activate
    policy
  ];
}
