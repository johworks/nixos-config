---
name: nixos-vm-lab
description: Validate a selected NixOS flake in the isolated QEMU lab when a candidate needs guest activation, runtime inspection, or visual testing.
---

# NixOS VM lab

John's `nixos-config` checkout provides `nixos-lab` for both local and external flakes. Use a distinct private state directory and SSH port per experiment. Add a compatibility module only when physical-host assumptions prevent guest operation.

On desktop, use the installed launcher's exact immutable path so its scoped approval applies. Evaluate trusted flakes and keep host credentials out of the guest. [Lab boundaries](/home/john/nixos-config/docs/nixos-lab.md)

Reuse the guest for iterations. Wait for the graphical session before exercising affected UI states and inspect the captures. For compositor-specific checks, use the [Hyprland lab](/home/john/nixos-config/docs/hyprland-lab.md). Record which behavior still needs physical validation and leave switching the physical host to the operator.
