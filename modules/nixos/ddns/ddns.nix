{ config, pkgs, lib, ... }:

let
  cfg = config.services.ddns.cloudflare;

  python = pkgs.python3.withPackages (ps: with ps; [
    requests
    cloudflare
  ]);

  ddnsScript = pkgs.writeText "update_cf_ddns.py"
    (builtins.readFile ./update_cf_ddns.py);

  ddnsRunner = pkgs.writeShellApplication {
    name = "cf-ddns";
    runtimeInputs = [ python ];
    text = ''
      exec ${python}/bin/python ${ddnsScript}
    '';
  };

  recordsForScript = map (record: {
    label = if record.name == null then record.recordName else record.name;
    zone_name = record.zoneName;
    record_name = record.recordName;
    ensure_dns_only = record.ensureDnsOnly;
  }) cfg.records;

  recordsFile = pkgs.writeText "ddns-records.json"
    (builtins.toJSON recordsForScript);

  envFilePath =
    if cfg.useSops then
      config.sops.secrets."ddns.env".path
    else
      "/etc/ddns/ddns.env";
in
{
  options.services.ddns.cloudflare = {
    enable = lib.mkEnableOption "Cloudflare DDNS updater";

    records = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule ({ ... }: {
          options = {
            name = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Optional label for logs; defaults to recordName.";
            };
            zoneName = lib.mkOption {
              type = lib.types.str;
              description = "Cloudflare zone name (e.g. example.com).";
            };
            recordName = lib.mkOption {
              type = lib.types.str;
              description = "Record name to update (e.g. home.example.com).";
            };

            ensureDnsOnly = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Create the A record if missing and keep Cloudflare proxying disabled.";
            };
          };
        })
      );
      default = [ ];
      description = "A records to keep in sync with the current public IP.";
    };

    useSops = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Use sops-nix to provide the Cloudflare API token.";
    };

    sopsFile = lib.mkOption {
      type = lib.types.path;
      default = ./secrets/cloudflare.env;
      description = "Sops file with CF_API_TOKEN in dotenv format.";
    };

    onBootSec = lib.mkOption {
      type = lib.types.str;
      default = "2min";
      description = "Initial timer delay after boot.";
    };

    interval = lib.mkOption {
      type = lib.types.str;
      default = "10min";
      description = "Timer interval between updates.";
    };

    randomizedDelaySec = lib.mkOption {
      type = lib.types.str;
      default = "30s";
      description = "Randomized delay to avoid synchronized runs.";
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.enable -> cfg.records != [ ];
          message = "services.ddns.cloudflare.enable is true but no records are configured.";
        }
      ];
    }

    (lib.mkIf (cfg.records != [ ]) {
      services.ddns.cloudflare.enable = lib.mkDefault true;
    })

    (lib.mkIf (cfg.enable && cfg.records != [ ]) {
      sops.secrets."ddns.env" = lib.mkIf cfg.useSops {
        sopsFile = cfg.sopsFile;
        format = "dotenv";
        restartUnits = [ "ddns-cloudflare.service" ];
      };

      environment.etc."ddns/ddns.env" = lib.mkIf (!cfg.useSops) {
        text = ''
          CF_API_TOKEN=your_api_token_here
        '';
        mode = "0400";
        user = "root";
        group = "root";
      };

      systemd.services.ddns-cloudflare = {
        description = "Update Cloudflare A record for dynamic IP";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        serviceConfig = {
          Type = "oneshot";
          DynamicUser = true;
          EnvironmentFile = envFilePath;
          Environment = [ "DDNS_RECORDS_PATH=${recordsFile}" ];
          ProtectSystem = "strict";
          ProtectHome = true;
          PrivateTmp = true;
          NoNewPrivileges = true;
          ReadWritePaths = [ "/tmp" ];
        };
        path = [ ddnsRunner ];
        script = ''
          cf-ddns
        '';
      };

      systemd.timers.ddns-cloudflare = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = cfg.onBootSec;
          OnUnitActiveSec = cfg.interval;
          RandomizedDelaySec = cfg.randomizedDelaySec;
          Unit = "ddns-cloudflare.service";
        };
      };
    })
  ];
}
