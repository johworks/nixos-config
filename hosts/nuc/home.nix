{
  config,
  pkgs,
  inputs,
  ...
}:
{

  imports = [
    ../../modules/home/profiles/base.nix
    ../../modules/home/profiles/server.nix
    (inputs.shared-nvim + "/home-manager/nvim.nix")
    ../../modules/home/git.nix
  ];

  beads.localServer = true;

  home.stateVersion = "25.05";

}
