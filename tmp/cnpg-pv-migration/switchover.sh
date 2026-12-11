#!/usr/bin/env bash
source "$(dirname -- "$0")/common.sh"
[[ $# == 0 ]] || fail 'Usage: switchover.sh'
require_context
candidate=$(pod_on khadgar)
leader=$(pod_on jaina)

preflight() {
  [[ $(primary) == "$leader" && $(pod_on khadgar) == "$candidate" ]] || fail 'Expected Jaina primary and Khadgar standby'
  require_new_binding khadgar "$candidate"
  require_sync "$leader" "$candidate"
  require_rw_endpoint "$leader"
}

preflight
printf 'Requesting a planned switchover from %s to %s; no force option.\n' "$leader" "$candidate"
confirm 'promote-khadgar'
preflight
cnpg promote "$CL" "$candidate"
p wait "cluster/$CL" --for="jsonpath={.status.currentPrimary}=$candidate" --timeout=10m
printf 'Wait until verify.sh khadgar passes with Khadgar primary before rebuilding Jaina.\n'
