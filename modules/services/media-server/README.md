# Media server

Moonfin on the TV connects to Jellyfin at `10.50.0.1:8096` over an isolated
Ethernet link. [Moonfin Web](https://n150.tail617a34.ts.net:8448/Moonfin/Web/)
uses Tailscale Serve. Both share Jellyfin watch history and use Moonbase for
Seerr requests, so Seerr has no separate tailnet endpoint.

## Network and storage

qBittorrent shares Gluetun's network namespace. Keep it bound to `tun0` in
the WebUI. Prowlarr uses Gluetun's HTTP proxy for all external requests.
Keep Sonarr and Radarr on loopback and leave indexer redirects disabled
so Prowlarr fetches torrent files through Mullvad.

Under `/mnt/backup/media`, the `movies` and `series` categories save to
`downloads/movies` and `downloads/series`. The libraries are sibling directories
of `downloads` on the same Btrfs subvolume. This lets imports share disk space
with seeding torrents. Jellyfin has read-only library access and cannot see
`downloads`.

## Settings outside Nix

Service connections, categories, naming, plugins and schedules live in the
application UIs. Restoring the Nix configuration alone won't recover these
settings or watch history. Jellyfin monitors both libraries in real time and
runs subtitle extraction, intro detection and trickplay generation overnight.

Edit [recyclarr.nix](recyclarr.nix) for quality preferences. Its daily sync
can overwrite UI edits.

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
