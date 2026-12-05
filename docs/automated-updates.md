# Agent-assisted updates

The operator approves and activates physical-host updates. Reboots are planned separately. A candidate build or guest test does not cover the real bootloader, GPU, peripherals, or service workflows. Review independent application pins and the [temporary-fix inventory](temporary-fixes.md) alongside report results. The private NUC composition and scheduling are tracked in Beads under `nixos-ofy`.

Candidate reports, logs, VM disks, and GC roots live together under the update state directory. Keep it private. After review, remove obsolete run roots with their artifacts so the store can collect them.

The preparer builds the candidate’s declared checks and the selected host outputs. The flake also exposes the checks together as `packages.x86_64-linux.flake-checks` for manual validation. A full flake check evaluates every host, which can realize unrelated closures while reference replacements are active.

## Signal recovery

Use the existing personal account's **Linked Devices** flow and scan the QR shown by the NUC transport's `link` command. Choose **Don't Transfer History** if offered. Registering the existing phone number as a new account would replace its registration. Use Note to Self for status only. Messages cannot serve as commands, approvals, or activation requests.

After linking, use the transport's inert test and confirm both delivery and a phone notification. Both were verified on 23 October 2026. If linking or sending times out, check the resulting state before retrying. Revoking **NUC Update Reports** in Signal disconnects the linked device. Treat its local state and any backups as account credentials.

Deploy the receiver first when adding report fields. A receiver with the older schema rejects new fields.
