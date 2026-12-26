{
  services.jellyfin = {
    enable = true;
    openFirewall = false;
  };

  users.users.jellyfin.extraGroups = [ "media" ];

  systemd.services.jellyfin.serviceConfig = {
    ReadOnlyPaths = [ "/mnt/backup/media" ];
    InaccessiblePaths = [ "/mnt/backup/media/downloads" ];
  };
}
