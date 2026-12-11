#!/usr/bin/env bash
source "$(dirname -- "$0")/common.sh"
[[ $# == 1 ]] || fail 'Usage: prepare-node.sh khadgar|jaina'
node=$1
peer=$(peer_of "$node")
require_context
pod=$(pod_on "$node")
peer_pod=$(pod_on "$peer")
[[ $(primary) == "$peer_pod" ]] || fail "$node must be the standby"
uid=$(p exec "$pod" -c postgres -- id -u)
gid=$(p exec "$pod" -c postgres -- id -g)
[[ $uid =~ ^[0-9]+$ && $gid =~ ^[0-9]+$ && $uid != 0 ]] || fail 'Unexpected PostgreSQL UID/GID'
name=prepare-cnpg-$node
printf 'Only proceed after checking the Talos user-volume mount and free space on %s.\n' "$node"
confirm "prepare-$node"
p create -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: $name
spec:
  nodeName: $node
  restartPolicy: Never
  automountServiceAccountToken: false
  containers:
    - name: prepare
      image: busybox:1.37.0
      securityContext:
        runAsUser: 0
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop: [ALL]
          add: [CHOWN, DAC_OVERRIDE]
      command:
        - sh
        - -ec
        - |
          df -h /disk
          mkdir -m 0700 /disk/cnpg
          chown $uid:$gid /disk/cnpg
          stat -c '%u:%g %a %n' /disk/cnpg
      volumeMounts:
        - name: disk
          mountPath: /disk
  volumes:
    - name: disk
      hostPath:
        path: $OLD_PATH
        type: Directory
EOF
if ! p wait "pod/$name" --for=jsonpath='{.status.phase}'=Succeeded --timeout=120s; then
  p logs "pod/$name" || true
  fail "Preparation did not succeed. Inspect pod/$name and the directory before retrying."
fi
p logs "pod/$name"
p delete "pod/$name"
