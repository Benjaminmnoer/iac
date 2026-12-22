#!/usr/bin/env bash
# Offline regression test; neither the real Pi agent nor GitHub is invoked.
set -euo pipefail

fail() {
    printf 'run-worker test: %s\n' "$1" >&2
    exit 1
}

launch_worker() {
    local checkout=$1
    local id=$2

    bash "$launcher" "$repo_root" "$checkout" "$id" <<< "$ASSIGNMENT"
}

expect_rejection() {
    local expected_message=$1
    local checkout=$2
    local id=$3
    local output

    rm -f -- "$MOCK_MARKER"
    if output=$(launch_worker "$checkout" "$id" 2>&1); then
        fail "unexpected success for $checkout ($id)"
    fi
    if [[ -e $MOCK_MARKER ]]; then
        fail "Pi was launched for a rejected assignment: $checkout ($id)"
    fi
    if [[ $output != *"$expected_message"* ]]; then
        fail "expected '$expected_message', got: $output"
    fi
}

# Keep the fixture independent of the checkout and the developer's Git settings.
test_directory=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
skill_directory=$(cd -P -- "$test_directory/../.agents/skills/backlog-process" && pwd -P)
launcher="$skill_directory/run-worker.sh"
[[ -x $launcher ]] || fail 'worker launcher missing or not executable'
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
while IFS= read -r variable_name; do
    unset "$variable_name"
done < <(git rev-parse --local-env-vars)
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL

repo_root="$fixture/original checkout"
task_worktree="$repo_root.backlog-worktrees/agent/DEV-001"
coordination_worktree="$repo_root.backlog-worktrees/backlog/test"
foreign_repo="$fixture/foreign checkout"
foreign_worktree="$fixture/foreign worktree"
detached_worktree="$fixture/detached"
nested_worktree="$repo_root/nested"
worktree_link="$fixture/link"
mock_bin="$fixture/bin"
task_id=DEV-001
other_task_id=DEV-002

for checkout in "$repo_root" "$foreign_repo"; do
    git init --quiet --template= -b main "$checkout"
    git -C "$checkout" commit --quiet --allow-empty -m 'Initial fixture'
done

# The task starts from the original base, without the coordination branch's backlog edits.
printf 'Base backlog\n' > "$repo_root/TODO.md"
git -C "$repo_root" add TODO.md
git -C "$repo_root" commit --quiet -m 'Track TODO.md'
base_commit=$(git -C "$repo_root" rev-parse HEAD)
git -C "$repo_root" worktree add --quiet -b backlog/test "$coordination_worktree" "$base_commit"
printf 'Processing checkpoint\n' > "$coordination_worktree/TODO.md"
git -C "$coordination_worktree" add -- TODO.md
git -C "$coordination_worktree" commit --quiet -m 'Checkpoint processing' -- TODO.md
checkpoint=$(git -C "$coordination_worktree" rev-parse HEAD)
[[ $(git -C "$repo_root" rev-parse refs/heads/backlog/test) == "$checkpoint" ]] || fail 'checkpoint is not on the backlog branch'
[[ $(git -C "$repo_root" rev-parse HEAD) == "$base_commit" ]] || fail 'checkpoint moved the original branch'
[[ -z $(git -C "$repo_root" status --porcelain) ]] || fail 'checkpoint modified the original checkout'
git -C "$repo_root" worktree add --quiet -b "agent/$task_id" "$task_worktree" "$base_commit"

actual_base=$(git -C "$task_worktree" rev-parse HEAD)
[[ $actual_base == "$base_commit" ]] || fail 'task worktree did not start from the original base'
[[ $(<"$task_worktree/TODO.md") == 'Base backlog' ]] || fail 'coordination edits leaked into the task worktree'

# Add worktrees that the launcher must reject, including one with a matching branch in another repo.
git -C "$foreign_repo" worktree add --quiet -b "agent/$task_id" "$foreign_worktree"
git -C "$repo_root" worktree add --quiet --detach "$detached_worktree"
git -C "$repo_root" worktree add --quiet -b "agent/$other_task_id" "$nested_worktree"
mkdir -p "$mock_bin" "$task_worktree/subdir"
ln -s "$task_worktree" "$worktree_link"

# Fake only the Pi executable so Git still checks real worktrees.
EXPECTED_CWD=$(cd -P -- "$task_worktree" && pwd -P)
export EXPECTED_CWD
export EXPECTED_BRANCH="agent/$task_id"
export EXPECTED_PROMPT="$skill_directory/worker.md"
export ASSIGNMENT=$'DEV-001 — Example task\n--not an option\n@not-an-input-file'
export MOCK_MARKER="$fixture/launched"
export PATH="$mock_bin:$PATH"
cat > "$mock_bin/pi" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail

# The coordinator's preflight may only list models, never send a prompt.
if [[ ${1:-} == --offline ]]; then
    [[ $* == '--offline --no-extensions --no-mcp --no-approve --no-skills --no-prompt-templates --list-models qwen3.8:27b-q4_K_M' ]] || exit 2
    printf '%s\n' "$MOCK_MODELS"
    exit "${MOCK_LIST_EXIT:-0}"
fi

# Mark every worker invocation, even if an assertion fails before a report is printed.
printf 'launch\n' >> "$MOCK_MARKER"
expected_args=(
    --print
    --no-session
    --no-extensions
    --no-mcp
    --no-approve
    --no-skills
    --no-prompt-templates
    --tools read,bash,edit,write
    --append-system-prompt "$EXPECTED_PROMPT"
    --model "ollama/qwen3.8:27b-q4_K_M"
)
if [[ $# != "${#expected_args[@]}" ]]; then
    printf 'Mock Pi received an unexpected number of arguments\n' >&2
    exit 1
fi
for expected_arg in "${expected_args[@]}"; do
    if [[ $1 != "$expected_arg" ]]; then
        printf 'Mock Pi expected %s, got %s\n' "$expected_arg" "$1" >&2
        exit 1
    fi
    shift
done

if [[ $PWD != "$EXPECTED_CWD" || ! -r $EXPECTED_PROMPT ]]; then
    printf 'Mock Pi received the wrong working directory or an unreadable prompt\n' >&2
    exit 1
fi
if [[ $(git branch --show-current) != "$EXPECTED_BRANCH" ]]; then
    printf 'Mock Pi was launched on the wrong branch\n' >&2
    exit 1
fi
if [[ $(cat) != "$ASSIGNMENT" ]]; then
    printf 'Mock Pi did not receive the assignment on stdin\n' >&2
    exit 1
fi
printf '%s\n' "${MOCK_REPORT:-worker report}"
exit "${MOCK_EXIT:-0}"
MOCK
chmod +x "$mock_bin/pi"

# Pi's search is fuzzy and its context column is rounded. Only the exact local
# model counts, and even a plausible result from a failed lookup is unsafe.
model_row='ollama qwen3.8:27b-q4_K_M 65.5K 16.4K no no'
distractors=$'other qwen3.8:27b-q4_K_M 65.5K 16.4K no no\nollama qwen3.8:27b-q4_K_M-extra 65.5K 16.4K no no'
export MOCK_MODELS="$distractors"$'\n'"$model_row"
bash "$launcher" --check-model >/dev/null || fail 'valid Pi model listing rejected'
for invalid in "$distractors" "${model_row/65.5K/128K}" "$model_row"$'\n'"$model_row"; do
    if MOCK_MODELS="$invalid" bash "$launcher" --check-model >/dev/null 2>&1; then
        fail 'unsafe Pi model listing accepted'
    fi
done
if MOCK_LIST_EXIT=17 bash "$launcher" --check-model >/dev/null 2>&1; then
    fail 'failed Pi lookup accepted'
fi
[[ ! -e $MOCK_MARKER ]] || fail 'preflight launched a worker'

# A successful run forwards the worker's report.
report=$(launch_worker "$task_worktree" "$task_id") || fail 'worker launch failed'
[[ -e $MOCK_MARKER ]] || fail 'launcher did not invoke Pi'
[[ $report == 'worker report' ]] || fail 'launcher did not forward the worker report'

# Resuming through a symlink keeps unfinished edits and ignores caller Git overrides.
printf 'unfinished\n' > "$task_worktree/unsaved"
report=$(GIT_DIR="$foreign_repo/.git" GIT_WORK_TREE="$foreign_repo" \
    launch_worker "$worktree_link" "$task_id") || fail 'worker resume failed'
[[ $report == 'worker report' ]] || fail 'resumed worker did not report back'
[[ -f "$task_worktree/unsaved" ]] || fail 'resuming removed unfinished work'
registered_worktrees=$(git -C "$repo_root" worktree list --porcelain)
worktree_count=$(grep -Fxc "branch refs/heads/agent/$task_id" <<< "$registered_worktrees") ||
    fail 'resumed task worktree is no longer registered'
[[ $worktree_count == 1 ]] || fail 'resuming created a duplicate worktree'

# A blocker is data for the coordinator, not permission to switch models or retry.
rm -f -- "$MOCK_MARKER"
ASSIGNMENT+=$'\n**Constraints**: Local only\n**Correction**: Preserve earlier edits'
blocked=$'**Status**: blocked\n**Reason**: context\n**Next action**: Reassess the reference set'
report=$(MOCK_REPORT="$blocked" launch_worker "$task_worktree" "$task_id") || fail 'blocked worker launch failed'
[[ $report == "$blocked" && $(<"$MOCK_MARKER") == launch ]] || fail 'blocker lost or worker relaunched'
[[ -f "$task_worktree/unsaved" ]] || fail 'blocked worker lost unfinished work'

# A failed Pi process must return the same exit status to the coordinator.
worker_status=0
MOCK_EXIT=17 launch_worker "$task_worktree" "$task_id" >/dev/null || worker_status=$?
[[ $worker_status == 17 ]] || fail "expected worker exit status 17, got $worker_status"

expect_rejection 'outside REPO_ROOT' "$repo_root" "$task_id"
expect_rejection "expected branch agent/$task_id" "$coordination_worktree" "$task_id"
expect_rejection 'invalid task ID' "$task_worktree" ../../main
expect_rejection 'invalid task ID' "$task_worktree" TASK-XXX
expect_rejection 'belongs to another repository' "$foreign_worktree" "$task_id"
expect_rejection 'outside REPO_ROOT' "$nested_worktree" "$other_task_id"
expect_rejection 'must be a Git checkout root' "$task_worktree/subdir" "$task_id"
expect_rejection "expected branch agent/$task_id" "$detached_worktree" "$task_id"
expect_rejection "expected branch agent/$other_task_id" "$task_worktree" "$other_task_id"
ASSIGNMENT=$' \t\n' expect_rejection 'task assignment is empty' "$task_worktree" "$task_id"

printf 'Worker launcher checks passed\n'
