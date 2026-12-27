{ lib, ... }:

let
  mediaUmask = lib.mkForce "0007";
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
    radarr.serviceConfig.UMask = mediaUmask;
    sonarr.serviceConfig = {
      UMask = mediaUmask;
      StateDirectoryMode = "0700";
    };
    prowlarr = {
      wants = [ "podman-gluetun.service" ];
      after = [ "podman-gluetun.service" ];
      environment = {
        HTTP_PROXY = "http://127.0.0.1:8888";
        HTTPS_PROXY = "http://127.0.0.1:8888";
        NO_PROXY = "localhost,127.0.0.1,::1";
      };
      # Podman translates the loopback proxy port to Gluetun's bridge address.
      serviceConfig = {
        IPAddressAllow = [
          "localhost"
          "10.88.0.0/16"
        ];
        IPAddressDeny = "any";
      };
    };
    seerr.environment.HOST = "127.0.0.1";
  };
}
