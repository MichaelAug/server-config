{ lib, ... }:

let
  manager.serviceConfig.UMask = lib.mkForce "0002";
in
{
  services.radarr = {
    enable = true;
    group = "media";
    settings.server.bindaddress = "127.0.0.1";
  };

  services.sonarr = {
    enable = true;
    group = "media";
    settings.server.bindaddress = "127.0.0.1";
  };

  services.prowlarr = {
    enable = true;
    settings.server.bindaddress = "127.0.0.1";
  };

  services.seerr = {
    enable = true;
    stateRevision = 1;
  };

  systemd.services = {
    radarr = manager;
    sonarr = manager;
    seerr.environment.HOST = "127.0.0.1";
  };
}
