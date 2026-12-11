#!/usr/bin/env bash
source "$(dirname -- "$0")/common.sh"
[[ $# == 1 ]] || fail 'Usage: verify.sh khadgar|jaina'
node=$1
peer=$(peer_of "$node")
require_context
current=$(primary)
pod=$(pod_on "$node")
peer_pod=$(pod_on "$peer")
require_new_binding "$node" "$pod"
if [[ $node == jaina ]]; then
  [[ $current == "$peer_pod" ]] || fail 'Expected Khadgar primary after rebuilding Jaina'
  require_new_binding khadgar "$peer_pod"
fi
case "$current" in
  "$pod") require_sync "$current" "$peer_pod" ;;
  "$peer_pod") require_sync "$current" "$pod" ;;
  *) fail 'Primary is not on Khadgar or Jaina' ;;
esac
require_rw_endpoint "$current"
printf 'Verified replacement on %s, current primary %s, and synchronous standby.\n' "$node" "$current"
