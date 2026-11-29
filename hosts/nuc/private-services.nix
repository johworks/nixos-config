{
  config,
  lib,
  pkgs,
  ...
}:

let
  domain = "goobhub.org";
  controlHost = "headscale.${domain}";
  tailnetDomain = "tail.${domain}";
  rssPort = 8681;
in
{
  services.headscale = {
    enable = true;
    port = 8092;
    settings = {
      server_url = "https://${controlHost}";
      log.level = "warn";
      dns = {
        base_domain = tailnetDomain;
        override_local_dns = false;
      };
      policy = {
        mode = "file";
        path = pkgs.writeText "headscale-policy.json" (
          builtins.toJSON {
            tagOwners."tag:rss" = [ "john@" ];
            acls = [
              {
                action = "accept";
                proto = "tcp";
                src = [ "john@" ];
                dst = [ "tag:rss:${toString rssPort}" ];
              }
            ];
          }
        );
      };
    };
  };

  services.nginx.virtualHosts.${controlHost} = {
    enableACME = true;
    forceSSL = true;
    extraConfig = "access_log off;";
    locations."/" = {
      proxyPass = "http://127.0.0.1:8092";
      proxyWebsockets = true;
      recommendedProxySettings = true;
      extraConfig = ''
        proxy_buffering off;
        proxy_read_timeout 300s;
      '';
    };
  };

  services.ddns.cloudflare.records = [
    {
      zoneName = domain;
      recordName = controlHost;
      ensureDnsOnly = true;
    }
  ];

  # Publish the DNS record before attempting the public certificate order.
  systemd.services."acme-order-renew-${controlHost}" = {
    wants = [ "ddns-cloudflare.service" ];
    after = [ "ddns-cloudflare.service" ];
    serviceConfig.Restart = lib.mkDefault "on-failure";
  };
  # The base unit requests a new order when the ordering unit changes.
  systemd.services."acme-${controlHost}".restartTriggers = [
    config.systemd.units."acme-order-renew-${controlHost}.service".unit
  ];

  # The NUC and LAN clients can reach the TLS endpoint without WAN hairpin NAT.
  services.dnsmasq.settings.host-record = [ "${controlHost},192.168.10.1" ];

  # Userspace mode leaves the router's kernel interface, routing and firewall
  # alone. It forwards allowed connections to a node's IP to the local port.
  services.tailscale = {
    enable = true;
    interfaceName = "userspace-networking";
    disableTaildrop = true;
  };

  services.miniflux = {
    enable = true;
    config = {
      LISTEN_ADDR = "127.0.0.1:${toString rssPort}";
      BASE_URL = "http://rss.${tailnetDomain}:${toString rssPort}";
      CREATE_ADMIN = false;
    };
  };

  services.postgresqlBackup.databases = [ "miniflux" ];

  # nixos-9nz: repair the observed template version before ensureDatabases.
  systemd.services.postgresql-setup.preStart = ''
    set -eu
    if [[ -f "${config.services.postgresql.dataDir}/standby.signal" ]]; then
      exit 0
    fi

    needs_repair=$(psql -X -At -v ON_ERROR_STOP=1 -d postgres -c "
      SELECT NOT pg_is_in_recovery()
        AND datcollversion = '2.40'
        AND pg_database_collation_actual_version(oid) = '2.42'
      FROM pg_database WHERE datname = 'template1'
    ")
    if [[ "$needs_repair" == t ]]; then
      psql -X -v ON_ERROR_STOP=1 -d template1 \
        -c 'REINDEX DATABASE template1' \
        -c 'ALTER DATABASE template1 REFRESH COLLATION VERSION'
    fi
  '';
}
