{ config, pkgs, ... }:

{
  # PostgreSQL major versions require a manual cluster migration before switching.
  services.postgresql.package = pkgs.postgresql_19;

  # Immich's built-in backup rejects PostgreSQL 19. Restic triggers this backup.
  services.postgresqlBackup = {
    enable = true;
    databases = [ config.services.immich.database.name ];
    pgdumpOptions = "--clean --if-exists";
    startAt = [ ];
  };

  # Create media directory if it doesn't exist
  systemd.tmpfiles.rules = [
    "d /srv/immich 0750 immich users -"
  ];

  services.immich = {
    enable = true;

    host = "127.0.0.1";
    port = 2283;

    mediaLocation = "/srv/immich";

    # Allow Immich to access the Intel GPU for transcoding.
    accelerationDevices = null;
  };

  users.users.immich.extraGroups = [
    "video"
    "render"
  ];
}
