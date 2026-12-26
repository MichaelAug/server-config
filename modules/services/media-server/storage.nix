{ pkgs, ... }:

let
  media = "/mnt/backup/media";
  downloads = "${media}/downloads";

  hdd = {
    bindsTo = [ "mnt-backup.mount" ];
    after = [ "mnt-backup.mount" ];
    unitConfig.ConditionPathIsMountPoint = "/mnt/backup";
  };

  libraryService = hdd // {
    requires = [ "media-directories.service" ];
    after = hdd.after ++ [ "media-directories.service" ];
  };

  # Only create directories on the mounted HDD. Leave existing modes and owners alone.
  directories = pkgs.writeText "media-directories.conf" ''
    d ${media} :2750 :root :media
    d ${media}/movies :2770 :radarr :media
    d ${media}/series :2770 :sonarr :media
    d ${downloads} :2770 :qbittorrent :media
  '';
in
{
  users.groups.media.gid = 1601;

  systemd.services = {
    media-directories = hdd // {
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = "qbittorrent";
        Group = "media";
        UMask = "0007";
        # Only tmpfiles needs root. Create categories as the downloads owner
        # so tmpfiles never traverses directories owned by different users.
        ExecStart = [
          "+${pkgs.systemd}/bin/systemd-tmpfiles --create ${directories}"
          "${pkgs.coreutils}/bin/mkdir -p ${downloads}/movies ${downloads}/series"
        ];
      };
    };

    radarr = libraryService;
    sonarr = libraryService;
    jellyfin = libraryService;
    podman-qbittorrent = libraryService;
  };
}
