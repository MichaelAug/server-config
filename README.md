# N150 Home Server

NixOS configuration for my home server, managed with flakes.

## Structure

All `.nix` files in `modules/` are automatically discovered and loaded by the flake. Each module should be self-contained around a particular system concern or service.

## Files and Directories Not Created by NixOS

The following must be created or supplied separately when setting up a new system:

| Path | Purpose |
|---|---|
| `/home/server/.ssh/authorized_keys` | SSH public keys used to authenticate the `server` user |
| `/var/lib/radicale/users` | File used by Radicale. Create using `htpasswd' |
| `/etc/rclone/proton.conf` | Rclone configuration containing the Proton Drive authentication credentials. |
| `/etc/restic/critical-password` | Restic password file for the critical and personal repositories and their copies |
| `/etc/restic/other-password` | Restic password file for the other repository and its copies |
| `/etc/beszel-agent.env` | Beszel agent enrollment key and token |
| `/var/lib/home-automation/password` | Shared camera and Frigate/HA MQTT password |
| `/var/lib/home-assistant/secrets.yaml` | Home Assistant YAML secrets |
| `/var/lib/AdGuardHome/AdGuardHome.yaml` | AdGuard Home state, including the administrator's bcrypt password hash |
| `/mnt/backup/media/movies` | Jellyfin movie library |
| `/home/server/.config/tv-wake.curl` | TV wake webhook URL. |

The rest of the service configuration and required system directories are created and managed by NixOS.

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
