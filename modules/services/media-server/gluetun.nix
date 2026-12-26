{ config, lib, ... }:

{
  systemd.services.podman-gluetun = {
    wants = [ "podman-qbittorrent.service" ];
    # Allow Podman to remove qBittorrent before replacing its network namespace.
    serviceConfig.RestartSec = "5s";
    serviceConfig.TimeoutStartSec = lib.mkForce 300;
  };

  virtualisation.oci-containers.containers.gluetun = {
    image = "docker.io/qmcgaw/gluetun:v3.41.1";
    capabilities.NET_ADMIN = true;
    devices = [ "/dev/net/tun:/dev/net/tun" ];
    podman.sdnotify = "healthy";
    # Podman needs an explicit health check for sdnotify=healthy.
    extraOptions = [
      ''--health-cmd=["/gluetun-entrypoint","healthcheck"]''
      "--health-interval=5s"
      "--health-timeout=5s"
      # Give Gluetun time to retry Mullvad relays before Podman kills it.
      "--health-start-period=90s"
      "--health-retries=3"
      "--health-on-failure=kill"
    ];
    environmentFiles = [ config.sops.secrets.gluetun.path ];
    environment = {
      VPN_SERVICE_PROVIDER = "mullvad";
      VPN_TYPE = "wireguard";
      FIREWALL = "on";
      DNS_UPSTREAM_RESOLVER_TYPE = "dot";
      HTTPPROXY = "on";
      HTTPPROXY_STEALTH = "on";
    };
    ports = [
      "127.0.0.1:8081:8081"
      "127.0.0.1:8888:8888"
    ];
  };
}
