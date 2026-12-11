#!/usr/bin/env bash
source "$(dirname -- "$0")/common.sh"
[[ $# == 1 ]] || fail 'Usage: pv-manifest.sh khadgar|jaina'
node=$1
peer_of "$node" >/dev/null
cat <<EOF
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: $(new_pv_of "$node")
spec:
  capacity:
    storage: 100Gi
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: $SC
  volumeMode: Filesystem
  local:
    path: $NEW_PATH
  nodeAffinity:
    required:
      nodeSelectorTerms:
        - matchExpressions:
            - key: kubernetes.io/hostname
              operator: In
              values:
                - $node
EOF
