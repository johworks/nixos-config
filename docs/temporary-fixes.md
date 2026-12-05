# Temporary fixes and their retirement

These entries track workarounds that need reconsideration, not a list of every
security setting. Beads is the authority for ownership, evidence, and review
dates. The inventory links the code to those tasks and explains what a safe
removal must preserve.

Review workarounds when their dependencies change or their Beads review is due. Record the removal test with the task. Keep intentional trust rules, database pins, and local bindings as policy. A candidate build is not a retirement test.

## Current inventory

| Beads task | Workaround and reason | Evidence needed before retirement |
| --- | --- | --- |
| `nixos-6y3` | `scripts/nixos-lab/qemu.nix` backports QEMU's EGL cleanup fix for the lab's 11.1.2, which crashed on exit with the desktop Radeon. | Confirm the selected QEMU source contains equivalent cleanup, then test real accelerated process exits and guest shutdown/restart in both labs. The version guard skips other versions; review an update rather than assuming they contain the fix. Existing runs keep their original launcher. |
| `nixos-ei7` | `hosts/desktop/configuration.nix` supplies a certificate for the r8125 module. | Confirm upstream produces the required certificate and validate the physical desktop's Ethernet and Secure Boot. |

Explicit CA distrust, database major-version pins, local service bindings, and
other intentional policies are not automatically retired when a package is
updated. For the original desktop security changes and limitations, see
[the desktop upgrade](security-upgrade-desktop-2026-10.md).
