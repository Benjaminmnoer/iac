# Talos local storage

`talos-local-path` is an opt-in StorageClass for filesystem PVCs on the Talos UserVolume mounted at `/var/mnt/local-volume`. Flux installs the pinned Rancher Local Path Provisioner chart from `infrastructure/controllers/local-path-provisioner/`, then reconciles the class in `infrastructure/config/base/`. The default StorageClass and the static `local-storage` class are unchanged.

## Prerequisites and new claims

- Verify that `/var/mnt/local-volume` is the root of the intended mounted filesystem on `khadgar` and `jaina`, and is visible to kubelet. Both the Kubernetes node names and `kubernetes.io/hostname` values must match the configured names. Update both the class topology and the HelmRelease `nodePathMap` when changing the storage nodes. The setup helper rejects a bind mount of a fallback directory on the system disk; it does not verify the disk's identity.
- Before provisioning claims, stop and detach any workloads that still mount the entire UserVolume root through a static PV, or migrate them off the root. A workload mounting the root can access every new PVC directory on that node. Do not mount that root into workloads again.
- Set `storageClassName: talos-local-path` on a **new** PVC. With `WaitForFirstConsumer`, it is normal for the claim to stay pending until a schedulable Pod references it. Use a node selector or affinity if a particular storage node is needed, not `spec.nodeName`, which bypasses the scheduler.
- For a non-root workload, set the Pod's `securityContext.fsGroup` to the group that needs write access (for example `1001` for Actual Budget). New directories start at `0770`; test writes as the workload's UID/GID before copying data. The helper is the only workload that needs `hostPath` access, in the dedicated `local-path-system` namespace.

The provisioner creates a unique subdirectory containing the PV identifier, namespace, and claim name. It does not adopt existing directories such as `cnpg` or `actual-budget`. A claim's requested size is not a filesystem quota: monitor free space on the shared node filesystem. Bound claims are pinned to one node and do not fail over. `Retain` leaves the PV and its data for manual recovery or cleanup after claim deletion; it is not a backup.

## Migrate existing data separately

Installing this StorageClass does not migrate any data or change bindings. Use a verified off-node backup and leave old storage intact until the replacement is checked. Do not try to change a bound PVC's `storageClassName` or a PV's `local.path` in place.

- **Actual Budget:** Check the live claim/PV and locate the real `/data` first. If the live PV still points at the UserVolume root, the in-progress path edit in Git will not move its data or update the live PV. Stop the app before a file-level backup or copy so SQLite is consistent. If the live PV still exposes the root, remove that exposure from the stopped workload before using the dynamic class. Create a new claim and use a temporary consumer to trigger provisioning and restore the backup into the new volume. Update `persistence.existingClaim` in `apps/actual-budget/release.yaml` only after the restore is verified. For a confirmed disposable install, use a fresh claim and skip the restore.
- **CloudNativePG:** Keep the existing instance claims on `local-storage` until there is a migration plan. For example, restore a verified CNPG backup into a new Cluster configured with `spec.storage.storageClass: talos-local-path`, validate it, and cut clients over after ensuring writes to the old cluster are accounted for. Editing the existing Cluster's storage class is not a data migration.
