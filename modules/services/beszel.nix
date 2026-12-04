{ serverLanIp, ... }:

{
  services.beszel = {
    hub = {
      enable = true;
      host = "0.0.0.0";
      port = 8090;

      environment = {
        APP_URL = "https://n150.tail617a34.ts.net:8449";
      };
    };

    agent = {
      enable = true;
      smartmon.enable = true;
      environmentFile = "/etc/beszel-agent.env";

      environment = {
        LISTEN = "127.0.0.1:45876";
        HUB_URL = "http://${serverLanIp}:8090";
        EXTRA_FILESYSTEMS = "/mnt/backup";

        # Read container status and metrics for Home Assistant and Frigate.
        DOCKER_HOST = "unix:///run/podman/podman.sock";
      };
    };
  };

  systemd.services.beszel-agent = {
    # Bring up the Podman API socket before the agent connects to it.
    wants = [ "podman.socket" ];
    after = [ "podman.socket" ];

    # Skip agent startup until its enrollment environment file exists.
    unitConfig.ConditionPathExists = "/etc/beszel-agent.env";

    serviceConfig = {
      # Access to the rootful Podman socket also permits managing containers.
      SupplementaryGroups = [ "podman" ];
    };
  };

  networking.firewall.interfaces.enp2s0.allowedTCPPorts = [ 8090 ];
}
