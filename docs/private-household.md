# Production NUC

The private household flake owns physical NUC activation. This public flake's `nuc-without-household` output exists for independent evaluation. Evaluating the production output requires access to the private checkout and uses its locked public input.

Private Git hosting limits source access. Nix stores inputs and generated configuration in locally readable paths. Keep credentials in SOPS or runtime secret storage. Removing a file from the current tree leaves old Git objects intact.
