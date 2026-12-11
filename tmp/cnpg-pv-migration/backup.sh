#!/usr/bin/env bash
source "$(dirname -- "$0")/common.sh"
[[ $# == 1 && -d $1 ]] || fail 'Usage: backup.sh /existing/encrypted/off-node/directory'
require_context
umask 077
dir=$(cd -- "$1" && pwd -P)
repo=$(cd -- "$(dirname -- "$0")/../.." && pwd -P)
[[ $dir != "$repo" && $dir != "$repo/"* ]] || fail 'Store the dump outside the repo'
current=$(primary)
file=$(mktemp "$dir/$CL-$(date -u +%Y%m%dT%H%M%SZ).XXXXXXXX.sql")
trap 'rm -f -- "$file" "$file.sha256"' EXIT
p exec "$current" -c postgres -- pg_dumpall -U postgres >"$file"
[[ -s $file ]] || fail 'Dump is empty'
[[ $(primary) == "$current" ]] || fail 'Primary changed during backup; retry after stabilization'
sha256sum -- "$file" >"$file.sha256"
trap - EXIT
printf 'Dump: %s\nChecksum: %s.sha256\nRestore-test it before continuing. The dump contains password hashes.\n' "$file" "$file"
