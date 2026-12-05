{ ... }:

let
  configDir = "/var/lib/esphome";
in
{
  virtualisation.podman.enable = true;

  virtualisation.oci-containers.containers.esphome = {
    image = "ghcr.io/esphome/esphome:2026.11.2@sha256:1898bdecfa289519a5a345178f33a10b9d90fee0600d85349660733098bd1e70";
    autoStart = true;
    pull = "newer";
    volumes = [
      "${configDir}:/config"
    ];
    extraOptions = [
      "--network=host"
    ];
  };

  systemd.tmpfiles.rules = [
    "d ${configDir} 0755 root root - -"
  ];

}
