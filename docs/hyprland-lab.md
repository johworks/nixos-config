# Hyprland development lab

Use `hyprlab` for Hyprland-specific verification from the public flake. Inspect screenshots of the affected states and retain useful artifacts before disposing of a run. A successful Nix evaluation does not validate Hyprland options or dispatchers. Live guest testing caught removed `dwindle:pseudotile` and standalone `togglesplit` support.

Hyprland 0.56.2 warned that legacy Hyprlang support would be removed in 0.57. Check the compositor's warning output as well as `configerrors` when changing formats.

Plasma is the desktop fallback while Hyprland is being tried. Validate monitors and scaling, GPU, audio, screen sharing, lock and suspend on the physical desktop before changing its default session. The VM cannot establish those workflows on actual hardware.

On 23 October 2026, the desktop guest passed 16 smoke checks with eight screenshots inspected. An offline guest deployment survived reboot, and a guest write to the same absolute path as a host probe left the host file intact. [Lab boundaries](nixos-lab.md)

The Noctalia lab uses the Omarchy-style shortcuts. Use Super+Space for the launcher, Super+Return for the terminal, and Right Alt for push-to-talk. To pass through the host's default microphone, start a stopped lab with `--window --microphone`.

On the workstation, `nixos-rebuild-approved test /home/john/nixos-config` builds the desktop configuration as the current user and asks for fresh graphical authorization to activate that store path. Use `switch` to select it for subsequent boots as well. The first activation that installs this helper uses the regular NixOS rebuild command.
