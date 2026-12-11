# Actual Budget

Flux reconciles this app through `apps/kustomization.yaml`. The community chart is pinned in `release.yaml`, and the service is routed through `kirintor-gateway` at <https://budget.kirintor.benjaminmnoer.dk>.

## Before Flux reconciles

1. Check that the [Talos local storage prerequisites](../../docs/talos-local-storage.md) are met. The `actual-budget-data-local-path` claim in `data-pvc.yaml` requests 10 GiB from `talos-local-path`. When the Pod is scheduled on `khadgar` or `jaina`, the provisioner creates a dedicated directory and binds the claim. The Pod uses `fsGroup: 1001` for write access. Do not substitute the default SMB class for Actual's SQLite files.
2. Resolve `budget.kirintor.benjaminmnoer.dk` to the existing Gateway from your LAN/VPN. The HTTPRoute does **not** enforce a source-IP allowlist. Verify that the Gateway is not reachable publicly through forwarding or a reverse proxy before enabling this route. If the Gateway is public, leave `httproute.yaml` out of this app's `kustomization.yaml` until private ingress is available.
3. On first visit over HTTPS, set a strong, unique server password in the web UI before giving other users access. There is no password in Git and no bank connection configured by default.

## Cut over from the static claim

The new claim starts empty. Before Flux reconciles the switch in `release.yaml`, check the live `actual-budget-data` claim and `actual-budget-local` PV to locate the old `/data`. The legacy `storage.yaml` is no longer included in the Kustomization. Its PV and claim were declared with Flux pruning disabled; verify those annotations on the live objects and keep the old storage until the cutover is verified.

If the existing data matters, stage the new claim separately and leave `persistence.existingClaim` on `actual-budget-data` for now. Stop the app and back up `/data` while SQLite is idle. If the old PV points at the UserVolume root, ensure the app no longer mounts it before provisioning the new claim. Use a temporary Pod with `fsGroup: 1001` to bind the new claim and restore the backup. Verify the restore and remove the temporary Pod before switching `persistence.existingClaim` to `actual-budget-data-local-path`. If the old data is disposable, no restore is needed, but still stop any Pod that mounts the volume root before provisioning.

## Backups and recovery

The single replica stores all server-side state under `/data`. Upgrades recreate the Pod to avoid overlapping writers, which causes a short outage. A bound local PV cannot fail over to another node.

Keep encrypted backups off the storage node: export budgets from Actual and back up the entire `/data` volume, including `server-files` and `user-files`. Stop the app before a file-level copy. To recover on a different node, use a fresh claim with a temporary restore Pod scheduled on that node, then point the app to the restored claim. Test restoration before relying on backups.

Flux pruning is disabled for the namespace and new PVC. The dynamically created PV inherits `Retain` from the class; neither setting protects against disk failure or manual deletion.
