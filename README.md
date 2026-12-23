# N150 Home Server

NixOS configuration for my home server, managed with flakes.

## Structure

All `.nix` files in `modules/` are automatically discovered and loaded by the flake. Each module should be self-contained around a particular system concern or service.

## Decrypt secrets on setup

Before the first rebuild, replace `/path/to/key.txt` with the path to the existing age private key for `secrets.yaml`. Run these commands from the repository root.

```bash
sudo install -d -m 0700 /var/lib/sops-nix
sudo install -m 0600 /path/to/key.txt /var/lib/sops-nix/key.txt
sudo nixos-rebuild switch --flake .#server
```

Verify the files and permissions with `sudo ls -la /run/secrets/`.

## Editing secrets

```bash
sudo env SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt EDITOR=hx sops edit secrets.yaml
sudo nixos-rebuild switch --flake .#server
```

## LAN Services

```text
http://192.168.0.91:3000 AdGuard Home
```

## Tailscale Serve

Tailscale Serve terminates HTTPS and reverse-proxies each port to the service's local HTTP port. All endpoints are tailnet-only.

```text
https://n150.tail617a34.ts.net:443
    → http://127.0.0.1:2283 Immich

https://n150.tail617a34.ts.net:8444
    → http://127.0.0.1:8123 Home Assistant

https://n150.tail617a34.ts.net:8445
    → http://127.0.0.1:8384 Syncthing

https://n150.tail617a34.ts.net:8446
    → http://127.0.0.1:5232 Radicale / CalDAV

https://n150.tail617a34.ts.net:8447
    → http://127.0.0.1:80 Frigate

https://n150.tail617a34.ts.net:8448
    → http://127.0.0.1:8096 Jellyfin

https://n150.tail617a34.ts.net:8449
    → http://127.0.0.1:8090 Beszel
```

## Rebuild

From the config directory:

```bash
sudo nixos-rebuild switch --flake .#server
```

Or using `nh`:

```bash
nh os switch .
```

## Updating Home Assistant and Frigate

Change the version tag in the `image` setting of the relevant module:

- Home Assistant: `modules/services/home-assistant-container.nix`
- Frigate: `modules/services/frigate-container.nix`
