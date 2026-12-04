{ pkgs, ... }:

{
  systemd.services.proton-restic-endpoint = {
    description = "Restic REST endpoint backed by Proton Drive";

    serviceConfig = {
      ExecStart = ''
        ${pkgs.rclone}/bin/rclone \
          --config /etc/rclone/proton.conf \
          serve restic proton:/backups \
          --addr 127.0.0.1:8080 \
          --protondrive-replace-existing-draft
      '';

      # We manually SIGTERM so it should be considered a success
      SuccessExitStatus = [ 143 ];

      User = "root";
      Environment = "HOME=/root";
    };
  };
}
