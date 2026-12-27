{ lib, pkgs, ... }:

let
  downloads = "/mnt/backup/media/downloads";

  # Never inherit the host resolver or a Podman bridge DNS forwarder.
  resolver = pkgs.writeText "vpn-resolv.conf" "nameserver 127.0.0.1\n";
in
{
  users.users.qbittorrent = {
    isSystemUser = true;
    uid = 1601;
    group = "media";
  };

  # Keep /config owned by qBittorrent rather than the rootful Podman service.
  systemd.tmpfiles.rules = [ "d /var/lib/qbittorrent 0700 qbittorrent media -" ];

  systemd.services.podman-qbittorrent = {
    bindsTo = lib.mkAfter [ "podman-gluetun.service" ];
    partOf = [ "podman-gluetun.service" ];
  };

  virtualisation.oci-containers.containers.qbittorrent = {
    image = "lscr.io/linuxserver/qbittorrent:5.2.4_v2.0.15-ls480";
    dependsOn = [ "gluetun" ];
    networks = [ "container:gluetun" ];
    capabilities.NET_RAW = false;
    extraOptions = [ "--mount=type=bind,src=${resolver},dst=/etc/resolv.conf,ro" ];
    environment = {
      PUID = "1601";
      PGID = "1601";
      UMASK = "007";
      WEBUI_PORT = "8081";
    };
    volumes = [
      "/var/lib/qbittorrent:/config"
      "${downloads}:${downloads}"
      "${downloads}:/downloads" # Cover the image’s default save path too.
    ];
  };
}
