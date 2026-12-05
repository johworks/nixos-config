{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/common/base.nix
    ../../modules/nixos/common/maintenance.nix
    ../../modules/nixos/common/hyprland.nix
    ../../modules/nixos/common/rebuild-approval.nix
  ];

  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.lanzaboote = {
    enable = true;
    configurationLimit = 5;
    pkiBundle = "/var/lib/sbctl";
    settings.timeout = "menu-force";
  };

  system.activationScripts.windows-boot-entry = ''
    install -D -m0644 ${pkgs.edk2-uefi-shell}/shell.efi /boot/efi/edk2-uefi-shell/shell.efi.unsigned
    ${pkgs.sbsigntool}/bin/sbsign \
      --key /var/lib/sbctl/keys/db/db.key \
      --cert /var/lib/sbctl/keys/db/db.pem \
      --output /boot/efi/edk2-uefi-shell/shell.efi \
      /boot/efi/edk2-uefi-shell/shell.efi.unsigned
    rm -f /boot/efi/edk2-uefi-shell/shell.efi.unsigned

    rm -f /boot/loader/entries/edk2-uefi-shell.conf
    install -D -m0644 ${pkgs.writeText "windows.conf" ''
      title Windows
      efi /efi/edk2-uefi-shell/shell.efi
      options -nointerrupt -nomap -noversion FS0:EFI\Microsoft\Boot\Bootmgfw.efi
      sort-key m_windows
    ''} /boot/loader/entries/windows.conf
  '';

  boot.extraModulePackages = [
    (config.boot.kernelPackages.r8125.overrideAttrs (old: {
      # Older r8125 packages skip modules_install and need a certificate;
      # newer packages already generate one before compressing the module.
      postFixup = (old.postFixup or "") + ''
        module="$out/lib/modules/${config.boot.kernelPackages.kernel.modDirVersion}/kernel/drivers/net/ethernet/realtek/r8125.ko"
        if [ ! -f "$module.cer" ]; then
          ${lib.getExe pkgs.kmodigest} "$module"
        fi
      '';
    }))
  ];
  boot.blacklistedKernelModules = [ "r8169" ]; # r8125 rev 0xc is too new

  networking.hostName = "desktop";

  networking.networkmanager.enable = true;

  services.xserver.enable = true;

  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;
  programs.hyprlock.enable = true;
  programs.noctalia.enable = true;
  hardware.i2c.enable = true;

  # Keep the session bus unchanged during the security upgrade; migrate separately.
  services.dbus.implementation = "dbus";

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  users.users.john = {
    isNormalUser = true;
    description = "john";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    packages = with pkgs; [
      kdePackages.kate
    ];
  };

  home-manager = {
    extraSpecialArgs = { inherit inputs; };
    users = {
      "john" = import ./home.nix;
    };
  };

  programs.firefox.enable = true;

  # Steam also enables the 32-bit Mesa drivers needed by older games.
  programs.steam.enable = true;

  environment.systemPackages = with pkgs; [
    vim
    git
    sbctl
    discord
    (pkgs.callPackage ./grok-bot.nix { })
  ];

  services.openssh.enable = true;

  system.stateVersion = "25.11";
}
