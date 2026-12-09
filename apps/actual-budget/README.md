# Actual Budget

Flux reconciles this app through `apps/kustomization.yaml`. The community chart is pinned in `release.yaml`, and the service is routed through `kirintor-gateway` at <https://budget.kirintor.benjaminmnoer.dk>.

## Before Flux reconciles

1. On Talos node `khadgar`, provision a dedicated persistent local filesystem mounted at `/var/mnt/actual-budget` (for example, a Talos `UserVolumeConfig` named `actual-budget` on a suitable disk). Allow at least 5 GiB and make the mount writable by UID/GID `1001:1001`, which the chart runs as. The PV in `storage.yaml` only references this mount; it cannot create it. If you choose a different node or mount path, update `storage.yaml`. Do not reuse the PostgreSQL volume or substitute the default SMB class for Actual's SQLite files.
2. Resolve `budget.kirintor.benjaminmnoer.dk` to the existing Gateway from your LAN/VPN. The HTTPRoute does **not** enforce a source-IP allowlist. Verify that the Gateway is not reachable publicly through forwarding or a reverse proxy before enabling this route. If the Gateway is public, leave `httproute.yaml` out of this app's `kustomization.yaml` until private ingress is available.
3. On first visit over HTTPS, set a strong, unique server password in the web UI before giving other users access. There is no password in Git and no bank connection configured by default.

## Backups and recovery

The single replica stores all server-side state under `/data`. Upgrades recreate the pod to avoid overlapping writers, which causes a short outage. The app cannot fail over to another node while using this local PV.

Keep encrypted backups off `khadgar`: export budgets from Actual and back up the entire `/data` volume, including `server-files` and `user-files`. Stop the app before a file-level copy so the SQLite state and budget files are consistent. To recover onto another node, restore to a dedicated local filesystem with the same ownership and provision a replacement PV and claim for that filesystem. Test restoration before relying on the backups.

Flux pruning is disabled for the namespace, PV, and PVC so removing the app from `apps/kustomization.yaml` does not discard its claim. The PV also uses `Retain`; neither setting protects against disk failure or manual deletion.
