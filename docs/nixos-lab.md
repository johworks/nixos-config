# NixOS experiment lab

Use the isolated guest for configuration iterations and the operator for physical-host activation. Preserve the running guest for repeated deploys so closure copies reuse its store. Rebuild the base and reset when testing a fresh guest or a new QEMU launcher. Retain screenshots and logs before discarding old VM state.

Use only trusted flakes and compatibility modules because evaluation and the VM launcher run on the host. Give concurrent runs distinct private state directories and SSH ports. Keep personal credentials and host mounts out of test guests. Physical GPU, monitors, bootloader, suspend and peripheral behavior need separate validation.

## Desktop permissions

Use the installed launcher's resolved immutable store path so the existing exact-path approval applies. Where a sandbox hides KVM or the render node, run the approved launcher as the ordinary host user. Keep approval scoped to that launcher. An earlier attempt to grant access to the two device files failed during sandbox setup with `Not a directory` despite adequate host device permissions.

SSH readiness can precede the graphical session. Inspect the actual visual states requested. The [Hyprland lab](hyprland-lab.md) provides compositor-specific verification.
