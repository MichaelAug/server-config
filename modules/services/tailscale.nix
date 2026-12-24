{
  services.tailscale.enable = true;

  # Syncthing transfers over TCP and QUIC.
  networking.firewall.interfaces.tailscale0 = {
    allowedTCPPorts = [ 22000 ];
    allowedUDPPorts = [ 22000 ];
  };
}
