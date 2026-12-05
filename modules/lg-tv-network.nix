# Provides an isolated network for the LG TV using the server as its
# gateway, restricting access to the host and home network while
# preserving internet connectivity through AdGuard-filtered DNS.
{
  lib,
  pkgs,
  serverLanIp,
  ...
}:

let
  # Give the USB adapter a stable name based on its permanent MAC address.
  tvInterface = "lg-tv";
  tvAdapterMac = "00:0a:cd:29:41:61";
  # Use the built-in Ethernet port and the home router for internet traffic.
  upstreamInterface = "enp2s0";
  upstreamGateway = "192.168.0.1";
  # Assign fixed addresses to the TV on their direct Ethernet link.
  tvGateway = "10.50.0.1";
  tvAddress = "10.50.0.2";
  # Set the reserved LAN IPv4 of the trusted workstation to enable Developer Mode access.
  developerLanIp = "192.168.0.103";
  developerPorts = "{ 9922, 9991 }";
  developerReply = "ip saddr ${tvAddress} ip daddr ${developerLanIp} tcp sport ${developerPorts} ct original ip saddr ${developerLanIp} ct original ip daddr ${tvAddress} ct direction reply ct state established";

  # Match replies to webOS connections initiated by Home Assistant on the N150.
  webosReply = "ip saddr ${tvAddress} ip daddr ${tvGateway} tcp sport { 3000, 3001 } ct original ip saddr ${tvGateway} ct original ip daddr ${tvAddress} ct direction reply ct state established";
  # The TV can stream Jellyfin from the gateway address on its own subnet.
  jellyfinRequest = "ip saddr ${tvAddress} ip daddr ${tvGateway} tcp dport 8096 ct direction original ct state { new, established }";

  rules = pkgs.writeText "lg-tv.nft" ''
    # Replace only the TV table in one nftables transaction.
    destroy table inet lg_tv
    table inet lg_tv {
      # Block private, shared, and other reserved IPv4 destinations.
      set non_internet_ipv4 {
        type ipv4_addr
        flags interval
        elements = {
          0.0.0.0/8, 10.0.0.0/8, 100.64.0.0/10, 127.0.0.0/8,
          169.254.0.0/16, 172.16.0.0/12, 192.0.0.0/24,
          192.0.2.0/24, 192.168.0.0/16, 198.18.0.0/15,
          198.51.100.0/24, 203.0.113.0/24, 224.0.0.0/3
        }
      }

      chain prerouting_guard {
        type filter hook prerouting priority -175; policy accept;
        iifname != "${tvInterface}" return
        # Drop IPv6, spoofed IPv4 sources, and invalid packets before routing.
        meta nfproto ipv6 counter drop
        ip saddr != ${tvAddress} counter drop
        ct state invalid counter drop
        # Exempt the approved local traffic before blocking private destinations.
        ip daddr ${tvGateway} meta l4proto { tcp, udp } th dport 53 return
        ${webosReply} return
        ${jellyfinRequest} return
        ${lib.optionalString (developerLanIp != null) "${developerReply} return"}
        ip daddr @non_internet_ipv4 counter drop
        meta l4proto { tcp, udp } th dport { 53, 853 } counter drop
      }

      chain dns_redirect {
        type nat hook prerouting priority -110; policy accept;
        # Use AdGuard's existing listener and preserve the TV's source address.
        iifname "${tvInterface}" ip saddr ${tvAddress} ip daddr ${tvGateway} \
          meta l4proto { tcp, udp } th dport 53 counter dnat ip to ${serverLanIp}
      }

      # Allow approved local services and replies to N150 webOS control.
      chain input_guard {
        type filter hook input priority -10; policy accept;
        iifname != "${tvInterface}" return
        ip saddr ${tvAddress} ip daddr ${serverLanIp} ct original ip daddr ${tvGateway} \
          ct status dnat meta l4proto { tcp, udp } th dport 53 counter accept
        ${webosReply} counter accept
        ${jellyfinRequest} counter accept
        counter drop
      }

      # Apply forwarding restrictions to traffic entering or leaving the TV link.
      chain forward_guard {
        type filter hook forward priority -10; policy accept;
        iifname "${tvInterface}" jump tv_outbound
        oifname "${tvInterface}" jump tv_inbound
      }

      chain tv_outbound {
        # Block destination NAT on the N150, including container port forwards.
        ct status dnat counter drop
        ${lib.optionalString (developerLanIp != null) ''
          # Return Developer Mode replies directly to the trusted workstation.
          oifname "${upstreamInterface}" rt ip nexthop ${developerLanIp} ${developerReply} counter accept
        ''}
        ip daddr @non_internet_ipv4 counter drop
        # Require the normal Ethernet route through the home router.
        oifname "${upstreamInterface}" ip saddr ${tvAddress} rt ip nexthop ${upstreamGateway} \
          ct direction original ct state { new, established, related } counter accept
        counter drop
      }

      # Allow internet replies and TCP connections from the trusted workstation.
      chain tv_inbound {
        ${lib.optionalString (developerLanIp != null) ''
          iifname "${upstreamInterface}" ip saddr ${developerLanIp} ip daddr ${tvAddress} \
            tcp dport ${developerPorts} ct direction original ct state { new, established } counter accept
        ''}
        iifname "${upstreamInterface}" ip daddr ${tvAddress} ct status snat \
          ct direction reply ct state { established, related } counter accept
        counter drop
      }

      # Use the N150's upstream IP as the source of forwarded TV traffic.
      chain internet_nat {
        type nat hook postrouting priority 90; policy accept;
        iifname "${tvInterface}" oifname "${upstreamInterface}" ip saddr ${tvAddress} counter masquerade
      }
    }
  '';
  loadRules = "${lib.getExe pkgs.nftables} -f ${rules}";
in
{
  # Let networkd manage the TV adapter while NetworkManager manages the uplink.
  networking.networkmanager.unmanaged = [ "mac:${tvAdapterMac}" "interface-name:${tvInterface}" ];
  # Enable IPv4 routing between interfaces.
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
  # Keep the existing NetworkManager resolver setup when enabling networkd.
  services.resolved.enable = false;

  systemd.network = {
    enable = true;
    wait-online.enable = false;
    links."10-lg-tv" = {
      matchConfig.PermanentMACAddress = tvAdapterMac;
      linkConfig.Name = tvInterface;
    };
    # Set a static IPv4 address and disable DHCP, link-local addressing, and IPv6 RAs.
    networks."10-lg-tv" = {
      matchConfig.Name = tvInterface;
      address = [ "${tvGateway}/24" ];
      networkConfig = {
        DHCP = "no";
        LinkLocalAddressing = "no";
        IPv6AcceptRA = false;
      };
    };
  };

  systemd.services = {
    # Install the firewall before networkd configures the TV interface.
    systemd-networkd = {
      requires = [ "lg-tv-firewall.service" ];
      after = [ "lg-tv-firewall.service" ];
    };

    lg-tv-firewall = {
      description = "LG TV network isolation";
      wantedBy = [ "multi-user.target" ];
      unitConfig.DefaultDependencies = false;
      after = [ "systemd-modules-load.service" ];
      before = [ "shutdown.target" ];
      conflicts = [ "shutdown.target" ];
      reloadIfChanged = true;
      # Keep the last valid table installed across stops and failed reloads.
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = loadRules;
        ExecReload = loadRules;
      };
    };
  };

  # These accepts also need to pass the existing NixOS host firewall.
  networking.firewall.interfaces.${tvInterface} = {
    allowedTCPPorts = [ 53 8096 ];
    allowedUDPPorts = [ 53 ];
  };
  # Add the TV to AdGuard's existing DNS client allowlist.
  services.adguardhome.settings.dns.allowed_clients = [ tvAddress ];
}
