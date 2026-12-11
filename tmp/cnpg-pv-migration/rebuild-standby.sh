#!/usr/bin/env bash
source "$(dirname -- "$0")/common.sh"
[[ $# == 1 ]] || fail 'Usage: rebuild-standby.sh khadgar|jaina'
node=$1
peer=$(peer_of "$node")
require_context
standby=$(pod_on "$node")
leader=$(pod_on "$peer")
claim=$(claim_of "$standby")
old_pv=$(pv_of "$claim")
new_pv=$(new_pv_of "$node")
claim_uid=$(p get pvc "$claim" -o jsonpath='{.metadata.uid}')

preflight() {
  [[ $(primary) == "$leader" && $(pod_on "$node") == "$standby" ]] || fail 'Topology changed'
  [[ $(sql "$leader" -Atc 'SELECT pg_is_in_recovery()') == f ]] || fail "$leader is not primary in PostgreSQL"
  [[ $(sql "$standby" -Atc 'SELECT pg_is_in_recovery()') == t ]] || fail "$standby is not in recovery"
  [[ $(claim_of "$standby") == "$claim" && $(pv_of "$claim") == "$old_pv" &&
     $(p get pvc "$claim" -o jsonpath='{.metadata.uid}') == "$claim_uid" ]] || fail 'Standby binding changed'
  cluster_json | jq -e '.spec.instances == 2 and .spec.storage.resizeInUseVolumes == false' >/dev/null ||
    fail 'Expected two instances and spec.storage.resizeInUseVolumes: false in Git'
  require_sync "$leader" "$standby"
  if [[ $node == jaina ]]; then
    require_new_binding khadgar "$leader"
  fi
  k get pv "$old_pv" -o json | jq -e --arg path "$OLD_PATH" --arg uid "$claim_uid" '
    .metadata.deletionTimestamp == null and .status.phase == "Bound" and .spec.local.path == $path
    and .spec.persistentVolumeReclaimPolicy == "Retain" and .spec.claimRef.uid == $uid' >/dev/null ||
    fail "Old PV $old_pv is not a retained bound PV at $OLD_PATH"
  k get pv "$new_pv" -o json | jq -e --arg path "$NEW_PATH" --arg sc "$SC" --arg node "$node" '
    .metadata.deletionTimestamp == null and .status.phase == "Available" and .spec.claimRef == null
    and .spec.storageClassName == $sc and .spec.local.path == $path and .spec.capacity.storage == "100Gi"
    and .spec.accessModes == ["ReadWriteOnce"] and .spec.volumeMode == "Filesystem"
    and .spec.persistentVolumeReclaimPolicy == "Retain"
    and .spec.nodeAffinity.required.nodeSelectorTerms == [{matchExpressions: [{
      key: "kubernetes.io/hostname", operator: "In", values: [$node]
    }]}]' >/dev/null || fail "$new_pv is not the expected available replacement PV"
  k get pv -o json | jq -e --arg pv "$new_pv" --arg sc "$SC" '
    [.items[] | select(.spec.storageClassName == $sc and
      (.status.phase == "Available" or .status.phase == "Pending")) | .metadata.name] == [$pv]' >/dev/null ||
    fail "More than one available or pending $SC PV; inspect competing bindings"
  k get pvc -A -o json | jq -e --arg sc "$SC" '
    all(.items[]; .spec.storageClassName != $sc or .status.phase == "Bound")' >/dev/null ||
    fail "A competing unbound $SC claim exists"
}

preflight
printf 'This deletes standby pod %s and claim %s. Old PV %s is retained.\n' "$standby" "$claim" "$old_pv"
printf 'Confirm only after testing the backup, preparing the new directory, and pausing writes.\n'
confirm "rebuild-$node"
preflight
p delete "pvc/$claim" "pod/$standby" --wait=false
printf 'Watch CNPG join and binding; then run verify.sh %s. Do not retry deletion blindly.\n' "$node"
