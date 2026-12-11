#!/usr/bin/env bash
# Source from the phase scripts; this file does not run cluster commands on its own.
set -euo pipefail

NS=postgres
CL=shared-pg-cluster
OLD_PATH=/var/mnt/local-volume
NEW_PATH=$OLD_PATH/cnpg
SC=local-storage

fail() { printf 'STOP: %s\n' "$*" >&2; exit 1; }

require_context() {
  : "${KUBE_CONTEXT:?Export KUBE_CONTEXT with the intended production kubeconfig context}"
  command -v kubectl >/dev/null || fail 'kubectl is required'
  command -v jq >/dev/null || fail 'jq is required'
  printf 'Context: %s; cluster: %s/%s\n' "$KUBE_CONTEXT" "$NS" "$CL" >&2
}

k() { kubectl --context="$KUBE_CONTEXT" "$@"; }
p() { k -n "$NS" "$@"; }
# kubectl requires the plugin name before any flags; CNPG parses these itself.
cnpg() { kubectl cnpg --context="$KUBE_CONTEXT" --namespace="$NS" "$@"; }

confirm() {
  local answer
  [[ -t 0 ]] || fail 'Interactive confirmation required'
  printf 'Type %s to proceed: ' "$1" >&2
  read -r answer
  [[ $answer == "$1" ]] || fail 'Not confirmed'
}

peer_of() {
  case "$1" in
    khadgar) printf '%s\n' jaina ;;
    jaina) printf '%s\n' khadgar ;;
    *) fail 'Specify khadgar or jaina' ;;
  esac
}

new_pv_of() { printf 'cnpg-subdir-pv-%s\n' "$1"; }
cluster_json() { p get cluster "$CL" -o json; }

primary() {
  cluster_json | jq -er '
    .status.currentPrimary as $p
    | select(($p // "") != "")
    | select((.status.targetPrimary // $p) == $p)
    | $p'
}

pod_on() {
  p get pods -l "cnpg.io/cluster=$CL" -o json |
    jq -er --arg node "$1" '
      [.items[] | select(.spec.nodeName == $node and .metadata.deletionTimestamp == null
                        and any(.status.conditions[]?; .type == "Ready" and .status == "True"))]
      | if length == 1 then .[0].metadata.name else error("expected one ready instance on " + $node) end'
}

claim_of() {
  p get pod "$1" -o json |
    jq -er '[.spec.volumes[] | .persistentVolumeClaim.claimName // empty]
            | if length == 1 then .[0] else error("expected exactly one PVC (check WAL/tablespaces)") end'
}

pv_of() {
  p get pvc "$1" -o json |
    jq -er 'select(.status.phase == "Bound" and .metadata.deletionTimestamp == null) | .spec.volumeName'
}

sql() { p exec "$1" -c postgres -- psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 "${@:2}"; }

require_sync() {
  local result
  result=$(p exec -i "$1" -c postgres -- psql -XAt -U postgres -d postgres \
    -v ON_ERROR_STOP=1 -v replica="$2" <<'SQL'
SELECT EXISTS (
  SELECT 1 FROM pg_stat_replication
  WHERE application_name = :'replica'
    AND state = 'streaming' AND sync_state IN ('sync', 'quorum')
);
SQL
  ) || fail 'Could not query replication'
  [[ $result == t ]] || fail "$2 is not a streaming synchronous standby of $1"
}

require_new_binding() {
  local claim pv
  claim=$(claim_of "$2")
  pv=$(pv_of "$claim")
  [[ $pv == "$(new_pv_of "$1")" ]] || fail "$2 is bound to $pv, not the new PV"
  k get pv "$pv" -o json | jq -e --arg path "$NEW_PATH" '.spec.local.path == $path' >/dev/null ||
    fail "$pv does not use $NEW_PATH"
}

require_rw_endpoint() {
  p get endpointslice -l "kubernetes.io/service-name=$CL-rw" -o json |
    jq -e --arg pod "$1" '
      [.items[].endpoints[]? | select(.conditions.ready == true) | .targetRef.name]
      | length > 0 and all(. == $pod)' >/dev/null || fail "Read-write service does not point only to $1"
}
