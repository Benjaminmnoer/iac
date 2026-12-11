#!/usr/bin/env bash
source "$(dirname -- "$0")/common.sh"
[[ $# == 0 ]] || fail 'Usage: status.sh'
require_context
current=$(primary)
printf 'Primary: %s\n' "$current"
cnpg status "$CL"
p get pod,pvc,job -l "cnpg.io/cluster=$CL" -o wide
k get pv -o 'custom-columns=NAME:.metadata.name,CLASS:.spec.storageClassName,PHASE:.status.phase,PATH:.spec.local.path,RECLAIM:.spec.persistentVolumeReclaimPolicy,CLAIM:.spec.claimRef.name'
for node in khadgar jaina; do
  pod=$(pod_on "$node")
  claim=$(claim_of "$pod")
  printf '%s: pod=%s claim=%s pv=%s\n' "$node" "$pod" "$claim" "$(pv_of "$claim")"
done
sql "$current" -c 'SELECT application_name, state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS replay_lag_bytes FROM pg_stat_replication;'
