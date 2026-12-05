{ serverLanIp, ... }:

{
  services.adguardhome = {
    enable = true;
    mutableSettings = true;
    openFirewall = false;

    settings = {
      http.address = "${serverLanIp}:3000";

      dns = {
        # Listen exclusively on the server's LAN address.
        bind_hosts = [ serverLanIp ];
        port = 53;

        allowed_clients = [ "192.168.0.0/24" ];

        # Use encrypted Quad9 DNS with malicious domain protection.
        upstream_dns = [ "https://dns.quad9.net/dns-query" ];
        bootstrap_dns = [ "9.9.9.9" "149.112.112.112" ];

        # Avoid forwarding client subnet information upstream.
        edns_client_subnet.enabled = false;

        enable_dnssec = true;

        # Improve DNS response times and resilience.
        cache_enabled = true;
        cache_optimistic = true;
      };

      # Leave DHCP management to the router.
      dhcp.enabled = false;

      filtering = {
        protection_enabled = true;
        filtering_enabled = true;
        filters_update_interval = 24;
      };

      # Retain query logs for troubleshooting without keeping
      # a long-term record of browsing activity.
      querylog = {
        enabled = true;
        interval = "168h";
      };

      statistics = {
        enabled = true;
        interval = "720h";
      };

      filters = [
        {
          # General advertising, tracking and telemetry protection.
          enabled = true;
          id = 1;
          name = "HaGeZi Multi PRO";
          url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.txt";
        }
        {
          # Additional LG smart TV telemetry protection.
          enabled = true;
          id = 2;
          name = "HaGeZi Native LG webOS Tracker";
          url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/native.lgwebos.txt";
        }
        {
          # Malware, phishing and other malicious domains.
          # Use Medium to limit memory consumption.
          enabled = true;
          id = 3;
          name = "HaGeZi Threat Intelligence Feeds Medium";
          url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/tif.medium.txt";
        }
      ];
    };
  };

  # Expose DNS and the administration interface on the LAN.
  networking.firewall.interfaces.enp2s0 = {
    allowedTCPPorts = [ 53 3000 ];
    allowedUDPPorts = [ 53 ];
  };

  systemd.services.adguardhome = {
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    # Restrict access to stored configuration and query logs.
    serviceConfig.StateDirectoryMode = "0700";
  };
}
