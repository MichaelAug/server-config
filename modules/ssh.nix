{ config, ... }:

{
  # Configure SSH server
  services.openssh = {
    enable = true;

    # Restrict each login to its own key list.
    authorizedKeysInHomedir = false;
    authorizedKeysFiles = [ "/run/secrets/authorized-keys-%u" ];

    settings = {
      PasswordAuthentication = false;
      PubkeyAuthentication = true;
      X11Forwarding = false;
      AllowAgentForwarding = false;
      PermitRootLogin = "no";
      KbdInteractiveAuthentication = false;
      ClientAliveInterval = 300;
      ClientAliveCountMax = 2;
      # Don't reveal unnecessary information
      VersionAddendum = null;
    };
  };

  # Configure SSH client
  programs.ssh.extraConfig = ''
    Host nix-desktop
      User restic
      IdentityFile ${config.sops.secrets.restic-ssh.path}
      IdentitiesOnly yes
  '';
}
