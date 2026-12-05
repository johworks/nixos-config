{
  pkgs,
  pkgsUnstable,
  inputs,
  ...
}:

{
  users.groups.media = { };

  users.users.john = {
    isNormalUser = true;
    description = "john";
    extraGroups = [
      "wheel"
      "media"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC6u080JUBY1CNv0JAsKbTe2pQ4d1cuyFykJrlJ5HIyh desktop->nuc"
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    extraSpecialArgs = {
      inherit inputs pkgsUnstable;
    };
    users = {
      "john" = import ./home.nix;
    };

    backupFileExtension = "backup";
  };

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
    settings.KbdInteractiveAuthentication = false;
    settings.PermitRootLogin = "no";
  };

  environment.etc."ssh/ssh_config".text = ''
    Host github.com
      HostName github.com
      User git
      IdentityFile /home/john/.ssh/github_id_ed25519
      IdentitiesOnly yes
  '';
}
