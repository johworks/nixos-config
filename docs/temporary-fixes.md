# Temporary fixes and their retirement

These entries track workarounds that need reconsideration, not a list of every
security setting. Beads is the authority for ownership, evidence, and review
dates. The inventory links the code to those tasks and explains what a safe
removal must preserve.

Review workarounds when their dependencies change or their Beads review is due. Record the removal test with the task. Keep intentional trust rules, database pins, and local bindings as policy. A candidate build is not a retirement test.

The CA bundle override allows only the three named emSign roots to be absent
from NSS input. If present, they are still explicitly distrusted; an unexpected
missing blocklist entry still fails the build. `certificate-filter` exercises
both the actual stable and unstable bundle builders and checks that present
incident roots are rejected. It is not a replacement for runtime TLS checks.
On 28 October the failed update candidate's stable NSS 3.126 and unstable NSS
3.131.1 system and standalone bundles rejected all four incident test chains
and accepted ordinary HTTPS. Candidate Python certifi, pip and fresh venv pip
bundles, and Node using the candidate system stores, passed the same checks.
The Signal JVM trust-store check passed. This did not retest every application
or change the deployed hosts.

## Current inventory

| Beads task | Workaround and reason | Evidence needed before retirement |
| --- | --- | --- |
| `nixos-9nz` | The NUC repairs the PostgreSQL 16 `template1` collation mismatch from libc 2.40 to 2.42 before declarative database creation. | Confirm the stored and runtime template versions match, verify Miniflux is healthy, then rebuild and verify both without the hook. |
| `nixos-6y3` | `scripts/nixos-lab/qemu.nix` backports QEMU's EGL cleanup fix for the lab's 11.1.2, which crashed on exit with the desktop Radeon. | Confirm the selected QEMU source contains equivalent cleanup, then test real accelerated process exits and guest shutdown/restart in both labs. The version guard skips other versions; review an update rather than assuming they contain the fix. Existing runs keep their original launcher. |
| `nixos-gr8` | `modules/nixos/common/security.nix` rewrites standalone CA bundles, certifi, pip's bundle and Python ensurepip wheels in stable and unstable closures. The ensurepip fix repackages the existing interpreter. | Trial removing each replacement independently and test the actual unmodified runtimes, including fresh venvs: all affected chains must be rejected and ordinary HTTPS must work. Preserve the intentional system distrust policy. Investigate older dependency copies separately under `nixos-nzf`; see the [security audit](security-audit-2026-10-22.md) and [desktop verification](security-upgrade-desktop-2026-10.md). |
| `nixos-07j` | The same module substitutes Electron 42; `hosts/desktop/home.nix` makes OpenCode's embedded Bun use the filtered system CA store. | Test each unmodified runtime independently against the affected chains and a successful ordinary HTTPS control, including Electron's relevant application mode. Preserve equivalent trust behavior. |
| `nixos-ufs` | `modules/nixos/stremio/stremio.nix` runs a maintained native runtime and enforces FFmpeg TLS verification and loopback binding. | Verify an alternative preserves verified TLS for redirects and nested media, loopback exposure, and actual playback/transcoding before removing the corresponding override. |
| `nixos-ei7` | `modules/nixos/matrix/matrix.nix` takes the Synapse module and packages from unstable on stable NUC; `hosts/desktop/configuration.nix` supplies a certificate for the r8125 module. | For Synapse, confirm stable supports the configured features and security requirements and verify messaging/calls and service behavior. For r8125, confirm upstream produces the required certificate and validate the physical desktop's Ethernet and Secure Boot. Review each independently. |

Explicit CA distrust, database major-version pins, local service bindings, and
other intentional policies are not automatically retired when a package is
updated. For the original security changes and limitations, see
[the desktop upgrade](security-upgrade-desktop-2026-10.md) and
[the NUC upgrade](security-upgrade-nuc-2026-10.md).
