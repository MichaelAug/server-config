{
  config,
  lib,
  pkgs,
  username,
  utils,
  ...
}:

let
  inherit (config.services.restic.backups) critical other;

  # Look up each copy source by repository name.
  repositories = {
    inherit critical other;

    # Personal snapshots arrive over SFTP without a local backup job.
    personal = {
      repository = "/srv/restic/personal";
      # Reuse the critical repository's password file.
      inherit (critical) passwordFile;
    };
  };

  localRetention = [
    "--keep-daily 7"
    "--keep-weekly 4"
    "--keep-monthly 6"
    "--keep-yearly 1"
  ];

  hddMount = "/mnt/backup";
  resticRuntimeDir = "/run/restic-backups-other";
  immichDb = config.services.immich.database.name;

  copyCommands =
    destination: names:
    map (
      name:
      let
        source = repositories.${name};
      in
      utils.escapeSystemdExecArgs [
        "${pkgs.restic}/bin/restic"
        "--repo"
        "${destination}/${name}"
        "--password-file"
        source.passwordFile
        "copy"
        "--from-repo"
        source.repository
        "--from-password-file"
        source.passwordFile
      ]
    ) names;
in
{
  environment.systemPackages = [ pkgs.restic ];

  systemd.tmpfiles.rules = [
    # Restic repositories stored on the internal SSD.
    #
    # Critical and other are managed locally by root.
    # Personal is populated remotely over SFTP by the server user.
    "d /srv/restic 0750 ${username} users -"
    "d ${repositories.personal.repository} 0700 ${username} users -"

    "d ${critical.repository} 0700 root root -"
    "d ${other.repository} 0700 root root -"
  ];

  services.restic.backups = {
    critical = {
      repository = "/srv/restic/critical";
      passwordFile = config.sops.secrets.restic-critical.path;

      paths = [
        config.sops.age.keyFile
        "/var/lib/radicale"
        "/home/${username}/Sync/Documents"
      ];

      timerConfig.OnCalendar = "02:30";
      pruneOpts = localRetention;
    };

    other = {
      repository = "/srv/restic/other";

      passwordFile = config.sops.secrets.restic-other.path;

      paths = [
        "${config.services.postgresqlBackup.location}/${immichDb}.sql.gz"
        "/srv/immich/backups"
        "/srv/immich/library"
        "/srv/immich/profile"
        "/srv/immich/upload"
        "/var/lib/home-assistant/backups"

        # Archives created by the applications.
        "/var/lib/radarr/.config/Radarr/Backups"
        "/var/lib/sonarr/.config/NzbDrone/Backups"
        "/var/lib/private/prowlarr/Backups"
        "/var/lib/jellyfin/data/backups"

        "/var/lib/jellyfin/config"
        "/var/lib/jellyfin/root/default"
        "/var/lib/jellyfin/plugins/configurations"
        "${resticRuntimeDir}/jellyfin.db"
        "/var/lib/private/seerr/settings.json"
        "${resticRuntimeDir}/db.sqlite3"
        "/var/lib/qbittorrent/qBittorrent"
      ];

      exclude = [
        "/var/lib/qbittorrent/qBittorrent/GeoDB"
        "/var/lib/qbittorrent/qBittorrent/logs"
      ];

      timerConfig.OnCalendar = "02:15";
      pruneOpts = localRetention;
    };
  };

  # Wait for a fresh backup, but still back up other data if it fails.
  systemd.services.restic-backups-other.wants = [ "postgresqlBackup-${immichDb}.service" ];
  systemd.services.restic-backups-other.after = [ "postgresqlBackup-${immichDb}.service" ];

  # Snapshot live databases into Restic's runtime directory, removed on exit.
  systemd.services.restic-backups-other.serviceConfig = {
    RuntimeDirectoryMode = "0700";
    # Let the other backups finish before reporting a missing database export.
    ExecStartPre = lib.mkAfter [
      "-${lib.getExe pkgs.sqlite} -readonly /var/lib/jellyfin/data/jellyfin.db '.backup ${resticRuntimeDir}/jellyfin.db'"
      "-${lib.getExe pkgs.sqlite} -readonly /var/lib/private/seerr/db/db.sqlite3 '.backup ${resticRuntimeDir}/db.sqlite3'"
    ];
    ExecStartPost = [
      "${pkgs.coreutils}/bin/test -s ${resticRuntimeDir}/jellyfin.db"
      "${pkgs.coreutils}/bin/test -s ${resticRuntimeDir}/db.sqlite3"
    ];
  };

  fileSystems.${hddMount} = {
    device = "UUID=cc6c2ee8-67ac-4c26-9f6c-2ed5840bfa65";
    fsType = "btrfs";

    # Allow boot with the external HDD unplugged.
    options = [ "nofail" ];
  };

  systemd.services.restic-copy-hdd = {
    description = "Replicate Restic repositories to HDD";

    serviceConfig = {
      Type = "oneshot";
      Environment = "HOME=/root";

      # Fail the service if HDD not mounted
      ExecStartPre = "${pkgs.util-linux}/bin/mountpoint -q ${hddMount}";

      ExecStart = copyCommands hddMount [
        "critical"
        "other"
        "personal"
      ];
    };
  };

  systemd.timers.restic-copy-hdd = {
    wantedBy = [ "timers.target" ];

    timerConfig.OnCalendar = "03:00";
  };

  systemd.services.proton-restic-copy = {
    description = "Copy critical and personal Restic repositories to Proton Drive";

    serviceConfig = {
      Type = "oneshot";
      Environment = "HOME=/root";
      TimeoutStartSec = "infinity";

      ExecStartPre = "${pkgs.systemd}/bin/systemctl start proton-restic-endpoint.service";

      ExecStart = copyCommands "rest:http://127.0.0.1:8080" [
        "critical"
        "personal"
      ];

      ExecStopPost = "${pkgs.systemd}/bin/systemctl stop proton-restic-endpoint.service";

      User = "root";
    };
  };

  systemd.timers.proton-restic-copy = {
    description = "Periodically copy critical and personal Restic repositories to Proton Drive";

    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnCalendar = "04:00";
      Persistent = true;
      RandomizedDelaySec = "30m";
    };
  };

  systemd.services.restic-copy-ssh = {
    description = "Copy Restic backups over SSH";

    serviceConfig = {
      Type = "oneshot";
      User = "root";
      Environment = "HOME=/root";
      TimeoutStartSec = "2h";

      ExecStart = copyCommands "sftp:restic@nix-desktop:/srv/restic" [
        "critical"
        "other"
      ];
    };
  };

  systemd.timers.restic-copy-ssh = {
    description = "Periodically copy Restic repositories over SSH";

    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnCalendar = "11:30";
      RandomizedDelaySec = "30m";
      Persistent = true;
    };
  };
}
