{ ... }:

{
  systemd.network.enable = true;

  networking = {
    networkmanager.enable = false;
    useNetworkd = true;
    useDHCP = false;
    hostName = "john-nuc";
  };

  systemd.network.netdevs = {
    # WAN uplink.
    "10-vlan10" = {
      netdevConfig = {
        Name = "vlan10";
        Kind = "vlan";
      };
      vlanConfig.Id = 10;
    };
    "20-vlan20" = {
      netdevConfig = {
        Name = "vlan20";
        Kind = "vlan";
      };
      vlanConfig.Id = 20;
    };
  };

  systemd.network.networks = {
    "10-enp1s0" = {
      matchConfig.Name = "enp1s0";
      networkConfig = {
        VLAN = [
          "vlan10"
          "vlan20"
        ];
        LinkLocalAddressing = "no";
      };
    };

    "20-vlan10" = {
      matchConfig.Name = "vlan10";
      DHCP = "ipv4";
      networkConfig.IPv6AcceptRA = false;
      networkConfig.IPv6SendRA = false;
      networkConfig.LinkLocalAddressing = "no";
      dhcpV4Config.UseDNS = false;
      linkConfig.RequiredForOnline = "routable";
    };

    "20-vlan20" = {
      matchConfig.Name = "vlan20";
      address = [ "192.168.10.1/24" ];
      networkConfig.IPv6AcceptRA = false;
      networkConfig.IPv6SendRA = false;
      networkConfig.LinkLocalAddressing = "no";
      linkConfig.RequiredForOnline = "carrier";
    };
  };

  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = "1";
    "net.ipv6.conf.all.disable_ipv6" = 1;
    "net.ipv6.conf.default.disable_ipv6" = 1;
  };

  networking.nat = {
    enable = true;
    externalInterface = "vlan10";
    internalInterfaces = [ "vlan20" ];
  };

  qos = {
    enable = true;
    wanInterface = "vlan10";
    # Start at 95% of the 300/300 Mbps plan; tune with loaded latency tests.
    downloadMbit = 285;
    uploadMbit = 285;
  };

  services.stubby = {
    enable = true;
    # Keep resolver policy explicit instead of building Stubby's example at eval time.
    settings = {
      appdata_dir = "/var/cache/stubby";
      resolution_type = "GETDNS_RESOLUTION_STUB";
      dns_transport_list = [ "GETDNS_TRANSPORT_TLS" ];
      tls_authentication = "GETDNS_AUTHENTICATION_REQUIRED";
      tls_query_padding_blocksize = 128;
      edns_client_subnet_private = 1;
      round_robin_upstreams = 1;
      idle_timeout = 10000;
      log_level = "GETDNS_LOG_NOTICE";
      upstream_recursive_servers = [
        {
          address_data = "1.1.1.1";
          tls_auth_name = "cloudflare-dns.com";
        }
        {
          address_data = "9.9.9.9";
          tls_auth_name = "dns.quad9.net";
        }
      ];
      listen_addresses = [
        "127.0.0.1@8053"
        "0::1@8053"
      ];
    };
  };

  services.dnsmasq = {
    enable = true;
    settings = {
      # Include loopback so the host's resolver (127.0.0.1) works at boot.
      interface = [
        "vlan20"
        "lo"
      ];
      # vlan20 can appear after dnsmasq during boot. Dynamic binding
      # avoids startup failures on reboot while still restricting interfaces.
      bind-dynamic = true;

      domain-needed = true;
      bogus-priv = true;
      no-resolv = true;
      server = [ "127.0.0.1#8053" ];

      dhcp-range = "192.168.10.50,192.168.10.200,24h";

      dhcp-option = [
        "option:router,192.168.10.1"
        "option:dns-server,192.168.10.1"
      ];

      domain = "lan";
      expand-hosts = true;
    };
  };

  # Router DNS/DHCP and management UIs belong on the LAN, not the WAN VLAN.
  networking.firewall.interfaces.vlan20 = {
    allowedTCPPorts = [
      53
      6052
      8091
      8123
    ];
    allowedUDPPorts = [
      53
      67
      5353
    ];
  };

  networking.nameservers = [ "127.0.0.1" ];
}
