# Talos Local Storage

This document describes the local storage provisioning setup for the Kubernetes cluster running on Talos nodes.

## Overview

The cluster uses **Rancher Local Path Provisioner** to dynamically provision persistent volumes backed by local filesystem paths on each node. This approach is ideal for:

- Single-replica stateful workloads (databases, caches)
- High-performance local storage requirements
- Workloads that don't require cross-node data access

## Storage Flow

1. **PVC Request**: Application requests a PersistentVolumeClaim with `storageClassName: local-path`
2. **Provisioning**: Local Path Provisioner creates a directory under the node-specific path
3. **Node Affinity**: PV is bound to a specific node (defined in `nodePathMap`)
4. **Pod Scheduling**: Pod scheduling respects node affinity, ensuring data locality

## Configuration

### Node Storage Paths

Each Talos node has a dedicated mount point for local volumes:

| Node    | Mount Point           | Purpose                         |
|---------|-----------------------|---------------------------------|
| khadgar | `/var/mnt/local-volume` | Local storage for workloads     |
| jaina   | `/var/mnt/local-volume` | Local storage for workloads     |

### StorageClass

The Local Path Provisioner creates a `StorageClass` named `local-path`:

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-path
provisioner: rancher.io/local-path
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
allowVolumeExpansion: true
```

Key features:
- **`WaitForFirstConsumer`**: PV provisioning is deferred until pod scheduling, enabling node affinity constraints
- **`Retain`**: Data is preserved on PVC deletion (manual cleanup required)
- **Dynamic provisioning**: No need to pre-create PVs for most use cases

## Usage

### Dynamic Provisioning (Recommended)

Most workloads should use dynamic provisioning via PVC:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: app-data
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: local-path
  resources:
    requests:
      storage: 50Gi
```

### Static Provisioning (Edge Cases)

For workloads requiring specific node placement or legacy migrations, static PVs can be created:

```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-khadgar-static
spec:
  capacity:
    storage: 100Gi
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: local-path
  volumeMode: Filesystem
  local:
    path: /var/mnt/local-volume/static-app
  nodeAffinity:
    required:
      nodeSelectorTerms:
        - matchExpressions:
            - key: kubernetes.io/hostname
              operator: In
              values:
                - khadgar
```

## Security

The provisioner runs with hardened security context:

- **Non-root**: Runs as UID 65534 (nobody)
- **Read-only root filesystem**
- **All capabilities dropped**
- **Seccomp profile**: RuntimeDefault
- **Resource limits**: CPU/memory constrained

### Volume Permissions

Provisioned volumes use `0777` permissions to support multi-tenant workloads running as different UIDs. The provisioner helper runs as UID 65534, but workload pods may run as arbitrary non-root users (e.g., Budget at 1001:1001). Since hostPath volumes don't automatically adjust group ownership via fsGroup, permissive directory permissions ensure all workloads can access their provisioned storage.

**Trade-off**: Relies on node-level isolation rather than restrictive directory permissions. For most homelab scenarios, this is acceptable given that each node's local volume mount point is dedicated and isolated.

## Limitations

### Node-Affinity Constraints

Local storage is tied to specific nodes. Consider:

1. **Node failure**: Data on failed nodes may be inaccessible until recovery
2. **Pod migration**: Pods cannot move across nodes without data migration
3. **No cross-node replication**: Unlike distributed storage solutions (Ceph, Longhorn)

### No Cross-Node Access

A PVC bound to `khadgar` cannot be accessed by pods on `jaina`. Design workloads accordingly:

- Use stateless services where possible
- Implement application-level replication for redundancy
- Consider active-passive patterns with external storage

## Maintenance

### Manual Cleanup

When a PVC is deleted with `Retain` policy, the PV persists:

```bash
# 1. Delete the PVC
kubectl delete pvc <name>

# 2. Manually clean up the volume directory
ssh khadgar "rm -rf /var/mnt/local-volume/<volume-id>"

# 3. Delete the orphaned PV
kubectl delete pv <pv-name>
```

### Adding New Nodes

To add a new node to local storage:

1. Configure `/var/mnt/local-volume` in Talos machine config
2. Add the node to `nodePathMap` in the HelmRelease values
3. Verify Flux syncs the changes

## Troubleshooting

### Provisioner Logs

```bash
kubectl logs -n local-path-system -l app=local-path-provisioner
```

## References

- [Rancher Local Path Provisioner](https://github.com/rancher/local-path-provisioner)
- [Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
- [Talos Machine Configuration](https://www.talos.dev/latest/learn-more/configuration/)
