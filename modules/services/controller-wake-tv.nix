{ config, pkgs, username, ... }:

{
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_JOYSTICK}=="1", TAG+="systemd", ENV{SYSTEMD_WANTS}+="controller-wake-tv.service"
  '';

  systemd.services.controller-wake-tv = {
    description = "Wake TV when controller connects";

    serviceConfig = {
      Type = "oneshot";
      User = username;
      ExecStart = ''
        ${pkgs.curl}/bin/curl -q \
          --config ${config.sops.secrets.tv-wake.path} \
          --request POST \
          --max-time 10 \
          --silent \
          --show-error \
          --fail
      '';
    };
  };
}
