{ pkgs, username, sops-nix, ... }:

{
  imports = [ sops-nix.nixosModules.sops ];

  environment.systemPackages = [ pkgs.age pkgs.sops ];

  sops = {
    defaultSopsFile = ../secrets.yaml;
    age = {
      keyFile = "/var/lib/sops-nix/key.txt";
      sshKeyPaths = [ ];
    };
    gnupg.sshKeyPaths = [ ];

    secrets = {
      "authorized-keys-${username}".owner = username;
      restic-critical = { };
      restic-other = { };
      restic-ssh = { };
      proton = { };
      frigate-config = { };
      gluetun.restartUnits = [ "podman-gluetun.service" ];
      radarr-api-key = { };
      sonarr-api-key = { };
      tv-wake.owner = username;
      radicale-users.owner = "radicale";
      beszel-agent.restartUnits = [ "beszel-agent.service" ];
      home-assistant.restartUnits = [ "podman-homeassistant.service" ];
      home-automation.restartUnits = [ "mosquitto.service" ];
    };
  };
}
