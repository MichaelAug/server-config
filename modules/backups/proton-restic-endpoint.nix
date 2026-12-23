{ config, pkgs, ... }:

{
  systemd.services.proton-restic-endpoint = {
    description = "Restic REST endpoint backed by Proton Drive";

    serviceConfig = {
      RuntimeDirectory = "proton-restic";
      RuntimeDirectoryMode = "0700";
      # Create a temporary writable copy of the Proton config for rclone.
      ExecStartPre = "${pkgs.coreutils}/bin/install -m 0600 ${config.sops.secrets.proton.path} /run/proton-restic/proton.conf";
      ExecStart = ''
        ${pkgs.rclone}/bin/rclone \
          --config /run/proton-restic/proton.conf \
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
