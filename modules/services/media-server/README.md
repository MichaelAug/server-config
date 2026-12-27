# Media server

Moonfin on the TV connects to Jellyfin over an isolated Ethernet link. The
[web clients](../../../README.md#services) share the same library and watch
history. Moonbase brings Seerr requests into Moonfin, so everyday viewing
doesn't require access to the admin interfaces.

## Administration

| Service | HTTPS port on Tailscale | Use |
| --- | --- | --- |
| Radarr | [8451](https://n150.tail617a34.ts.net:8451) | Movies and imports |
| Sonarr | [8452](https://n150.tail617a34.ts.net:8452) | Series and missing episodes |
| Prowlarr | [8453](https://n150.tail617a34.ts.net:8453) | Indexers and sync |
| Seerr | [8454](https://n150.tail617a34.ts.net:8454) | Requests and approvals |
| qBittorrent | [8081](https://n150.tail617a34.ts.net:8081) | Torrents and seeding limits |

Tailscale Serve provides HTTPS while the admin interfaces stay on loopback. qBittorrent checks the port in the Host header, so its Serve and WebUI ports must match.

```bash
sudo tailscale serve --bg --https=8451 http://127.0.0.1:7878
sudo tailscale serve --bg --https=8452 http://127.0.0.1:8989
sudo tailscale serve --bg --https=8453 http://127.0.0.1:9696
sudo tailscale serve --bg --https=8454 http://127.0.0.1:5055
sudo tailscale serve --bg --https=8081 http://127.0.0.1:8081
tailscale serve status
```

## VPN isolation

Native NixOS services keep most of the stack independent of the VPN.
qBittorrent shares Gluetun's network namespace so the VPN firewall also
covers its traffic. Keep it bound to `tun0` as a second safeguard. Gluetun
must be healthy before qBittorrent starts.

Prowlarr uses Gluetun's HTTP proxy for external requests. Its network rules
allow only loopback and the Podman bridge to prevent direct internet access
during outages. Keep Radarr and Sonarr on loopback and disable indexer
redirects so Prowlarr fetches torrent files through the proxy.

## Storage and cleanup

The media services that use the HDD wait for `/mnt/backup` to mount so a
missing disk can't accidentally fill the NVMe. Private application state stays
on the NVMe. Only the media directories need shared group access.

Under `/mnt/backup/media`, keep `downloads/movies` and `downloads/series` on
the same Btrfs subvolume as `movies` and `series`. Hardlinks let torrents
seed without a second copy. qBittorrent sees only downloads, while Jellyfin
gets read-only library access and never scans incomplete downloads.

Stop torrents at a ratio of 1.0 or after 72 hours. Leave removal to Radarr
and Sonarr so they can finish importing before the download is deleted.

## Configuration and playback

Manage connections, indexers, naming, plugins and schedules in the application
UIs to keep private settings out of Git. SOPS supplies credentials needed by
Nix-managed services. Edit [recyclarr.nix](recyclarr.nix) for shared quality
preferences because the daily sync can overwrite profile changes in the UIs.

Everyday (1080p) and Cinema (2160p HDR) favour Direct Play and avoid automatic
upgrades to conserve HDD space. Jellyfin monitors both libraries in real time
so new imports appear quickly. Subtitle extraction, intro detection and
trickplay generation run overnight to keep the server responsive during playback.

## Backups

At 02:15 each night, [Restic](../../backups/restic.nix) saves application
state to the `other` repository on the NVMe. Scheduled jobs copy it to the
external HDD and desktop. Movies, episodes and downloads are excluded.

- Radarr, Sonarr and Prowlarr create their own daily archives. Restic picks
  up those archives and any manual Jellyfin backups.
- The job takes live SQLite snapshots of Jellyfin and Seerr to preserve watch
  history and requests. In Restic, look under `/run/restic-backups-other/`
  for `jellyfin.db` and `db.sqlite3` respectively.
- Restic also saves Jellyfin library and plugin settings, Moonfin preferences,
  Seerr settings and qBittorrent configuration and resume data.
