{ serverLanIp, ... }:

{
  services.adguardhome = {
    enable = true;
    mutableSettings = true;
    openFirewall = false;
    settings = {
      http.address = "${serverLanIp}:3000";
      dns = {
        bind_hosts = [ serverLanIp ];
        port = 53;
        allowed_clients = [ "192.168.0.0/24" ];
        upstream_dns = [ "https://dns.quad9.net/dns-query" ];
        bootstrap_dns = [ "9.9.9.9" "149.112.112.112" ];
      };
      dhcp.enabled = false;
      filtering.filtering_enabled = true;
      querylog = {
        enabled = true;
        interval = "168h";
      };
      statistics.enabled = true;
      filters = [
        {
          enabled = true;
          id = 1;
          name = "HaGeZi Multi Normal";
          url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/multi.txt";
        }
        {
          enabled = true;
          id = 2;
          name = "HaGeZi Native LG webOS Tracker";
          url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/native.lgwebos.txt";
        }
      ];
    };
  };

  networking.firewall.interfaces.enp2s0 = {
    allowedTCPPorts = [ 53 3000 ];
    allowedUDPPorts = [ 53 ];
  };

  systemd.services.adguardhome = {
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    serviceConfig.StateDirectoryMode = "0700";
  };
}
