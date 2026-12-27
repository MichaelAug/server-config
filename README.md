# N150 Home Server

## Structure

All `.nix` files under `modules/` are automatically loaded by the flake.

## Initial setup

Before the first rebuild, replace `/path/to/key.txt` with the path to the existing age private key for `secrets.yaml`. Run these commands from the repository root.

```bash
sudo install -d -m 0700 /var/lib/sops-nix
sudo install -m 0600 /path/to/key.txt /var/lib/sops-nix/key.txt
```

Follow the [rebuild instructions](#rebuild), then verify the files and permissions with `sudo ls -la /run/secrets/`.

## Editing secrets

```bash
sudo SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt sops edit secrets.yaml
```

## Services

Web services are accessible over HTTPS through Tailscale Serve.

| Service | HTTPS port |
| --- | --- |
| Immich | [443](https://n150.tail617a34.ts.net) |
| Home Assistant | [8444](https://n150.tail617a34.ts.net:8444) |
| Syncthing | [8445](https://n150.tail617a34.ts.net:8445) |
| Radicale | [8446](https://n150.tail617a34.ts.net:8446) |
| Frigate | [8447](https://n150.tail617a34.ts.net:8447) |
| Jellyfin | [8448](https://n150.tail617a34.ts.net:8448) |
| Moonfin Web | [8448](https://n150.tail617a34.ts.net:8448/Moonfin/Web/) |
| Beszel | [8449](https://n150.tail617a34.ts.net:8449) |
| AdGuard Home | [8450](https://n150.tail617a34.ts.net:8450) |

### Configure Tailscale Serve

```bash
sudo tailscale serve --bg --https=443 http://127.0.0.1:2283
sudo tailscale serve --bg --https=8444 http://127.0.0.1:8123
sudo tailscale serve --bg --https=8445 http://127.0.0.1:8384
sudo tailscale serve --bg --https=8446 http://127.0.0.1:5232
sudo tailscale serve --bg --https=8447 http://127.0.0.1:80
sudo tailscale serve --bg --https=8448 http://127.0.0.1:8096
sudo tailscale serve --bg --https=8449 http://127.0.0.1:8090
sudo tailscale serve --bg --https=8450 http://127.0.0.1:3000
tailscale serve status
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

## Updating containers

Change the version tag in the `image` setting of the relevant module:

- Home Assistant: `modules/services/home-assistant-container.nix`
- Frigate: `modules/services/frigate-container.nix`
