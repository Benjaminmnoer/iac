# Temporary CNPG local-PV migration scripts

Run from the repo root on an admin workstation. **Do not run the scripts as a batch.** The destructive step prompts for confirmation, but cannot verify that you tested a restore, paused writes, or checked the Talos mount. These are one-off scripts, not part of Flux. Don't commit this directory or put database dumps in the repo.

## Before the maintenance window

```bash
export KUBE_CONTEXT='<production kubeconfig context>'
D=tmp/cnpg-pv-migration
bash "$D/status.sh"
```

Confirm Jaina is primary, Khadgar is synchronous standby, and both old PVs point to `/var/mnt/local-volume` with `Retain`. Pause writes from Harbor, OneDev, Vaultwarden, and other clients. Keep Actual Budget stopped while it references the overlapping root path. Writes may block during each rebuild even if some clients aren't paused.

```bash
bash "$D/backup.sh" /existing/encrypted/off-node/directory
```

Verify the checksum (`sha256sum -c /path/to/dump.sql.sha256`). Restore with `psql "$RESTORE_DSN" -X -v ON_ERROR_STOP=1 -f /path/to/dump.sql` into **disposable PostgreSQL 16**, with the required extensions and a distinct bootstrap superuser. Check all three databases and representative data. `RESTORE_DSN` must not point at production. Stop if the restore fails. Keep the dump private; it contains PostgreSQL role password hashes.

## Khadgar

1. Check Talos `volumestatus` and `mountstatus` via `talosctl -n <khadgar-endpoint> get <resource>`. Verify `/var/mnt/local-volume` is the intended live mount with space for both copies. Run `bash "$D/prepare-node.sh" khadgar`. This creates a temporary root pod with the existing directory mounted as `hostPath`; if denied, use your approved node-maintenance mechanism instead. It fails if the destination already exists. Inspect failures before retrying.
2. Add **only** the Khadgar replacement PV. Review the generated YAML before appending it to `infrastructure/config/postgres/persistentvolume.yaml`. Add `resizeInUseVolumes: false` under `spec.storage` in `infrastructure/config/postgres/cluster.yaml`. **Keep both original PV definitions unchanged.** Commit only the intended GitOps changes and let Flux reconcile.

   ```bash
   bash "$D/pv-manifest.sh" khadgar
   git diff --check
   kubectl --context="$KUBE_CONTEXT" kustomize infrastructure/config/postgres >/dev/null
   # After the commit is on the branch Flux watches:
   flux --context="$KUBE_CONTEXT" reconcile kustomization infrastructure-config -n flux-system --with-source
   ```

3. Run `bash "$D/rebuild-standby.sh" khadgar`. It checks that the new PV is the only available matching storage and issues the CNPG-documented PVC + pod deletion without waiting in between. Do not delete the old PV. Watch the replacement join and claim binding:

   ```bash
   kubectl --context="$KUBE_CONTEXT" -n postgres get pod,pvc,job -l cnpg.io/cluster=shared-pg-cluster -w
   ```

4. Run `bash "$D/verify.sh" khadgar`. Do not switch over until this passes. Run `bash "$D/switchover.sh"`, then wait for `bash "$D/status.sh"` to show Khadgar as primary and `bash "$D/verify.sh" khadgar` to pass again with Jaina rejoined as a synchronous standby.

## Jaina and finish

Repeat the Talos mount/free-space checks on Jaina. Run `bash "$D/prepare-node.sh" jaina`, then add the PV from `bash "$D/pv-manifest.sh" jaina` via GitOps as above. Keep the old PVs. After Flux reconciles, run `bash "$D/rebuild-standby.sh" jaina`, watch the join, and run `bash "$D/verify.sh" jaina`. This checks both replacement bindings and synchronous replication with Khadgar primary.

Smoke-test the application databases before reopening writes. Remove the temporary `resizeInUseVolumes: false` setting via GitOps. Keep the old PVs and files for now. They are **not a rollback copy** after the cluster advances; don't clear their claim refs, remove finalizers, or recursively clean `/var/mnt/local-volume`. Move Actual Budget to its own writable path in a separate change.

If a step fails, stop and inspect status, claims, and events. Do not rerun a deletion blindly or touch the active primary. For the rebuild procedure, see [CNPG storage migration](https://github.com/cloudnative-pg/cloudnative-pg/blob/v1.30.0/docs/src/storage.md).
