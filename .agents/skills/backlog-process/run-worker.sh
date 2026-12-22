#!/usr/bin/env bash
set -euo pipefail

fail() {
    printf 'run-worker: %s\n' "$1" >&2
    exit 1
}

# Resolve symlinks without changing the caller's working directory.
physical_directory() {
    (cd -P -- "$1" && pwd -P)
}

git_directory() {
    local checkout=$1
    local path_option=$2
    local directory

    directory=$(git -C "$checkout" rev-parse --path-format=absolute "$path_option") || return 1
    physical_directory "$directory"
}

worker_model='ollama/qwen3.5:27b-q4_K_M'
isolation=(--no-extensions --no-mcp --no-approve --no-skills --no-prompt-templates)

# Check once before the coordinator claims work. Pi's search is fuzzy and
# --list-models displays 65,536 tokens as 65.5K. This does not query Ollama.
if [[ $# == 1 && $1 == --check-model ]]; then
    if ! pi --offline "${isolation[@]}" --list-models "${worker_model#*/}" </dev/null 2>/dev/null |
        awk -v model="$worker_model" '
            $1 "/" $2 == model { matches++; context = $3 }
            END { exit !(matches == 1 && (context == "65.5K" || context == "65536")) }
        '; then
        fail "expected one $worker_model with 65.5K context in Pi; check --list-models and contextWindow (65536)"
    fi
    printf 'Pi lists %s with 65.5K context\n' "$worker_model"
    exit 0
fi

if [[ $# != 3 ]]; then
    fail 'usage: run-worker.sh --check-model | REPO_ROOT WORKTREE TASK_ID < assignment.md'
fi

repo_path=$1
worktree_path=$2
task_id=$3
expected_branch="agent/$task_id"

# TASK-XXX is the template in TODO.md, not a runnable task.
if [[ ! $task_id =~ ^[A-Z][A-Z0-9]*(-[A-Z0-9]+)+$ || $task_id == TASK-XXX ]]; then
    fail 'invalid task ID'
fi
if [[ -t 0 ]]; then
    fail 'provide the task assignment on stdin'
fi
if ! command -v pi >/dev/null; then
    fail 'pi is not on PATH'
fi

# A caller's Git variables must not redirect these checks to another checkout.
while IFS= read -r variable_name; do
    unset "$variable_name"
done < <(git rev-parse --local-env-vars)

script_directory=$(dirname -- "${BASH_SOURCE[0]}")
skill_directory=$(physical_directory "$script_directory") || fail 'cannot locate the worker prompt'
worker_prompt="$skill_directory/worker.md"
if [[ ! -r $worker_prompt ]]; then
    fail 'cannot read worker.md'
fi

repo_root=$(physical_directory "$repo_path") || fail 'cannot enter the repository root'
worktree=$(physical_directory "$worktree_path") || fail 'cannot enter the task worktree'

repo_top_level=$(git_directory "$repo_root" --show-toplevel) || fail 'REPO_ROOT must be a Git checkout root'
if [[ $repo_top_level != "$repo_root" ]]; then
    fail 'REPO_ROOT must be a Git checkout root'
fi
if [[ $worktree == "$repo_root" || $worktree == "$repo_root/"* ]]; then
    fail 'task worktree must be outside REPO_ROOT'
fi
worktree_top_level=$(git_directory "$worktree" --show-toplevel) || fail 'WORKTREE must be a Git checkout root'
if [[ $worktree_top_level != "$worktree" ]]; then
    fail 'WORKTREE must be a Git checkout root'
fi

# Linked worktrees share the repository's common Git directory but have their own Git directory.
repo_git_directory=$(git_directory "$repo_root" --git-common-dir) || fail 'cannot identify the repository'
worktree_common_directory=$(git_directory "$worktree" --git-common-dir) || fail 'worktree belongs to another repository'
if [[ $worktree_common_directory != "$repo_git_directory" ]]; then
    fail 'worktree belongs to another repository'
fi
worktree_git_directory=$(git_directory "$worktree" --git-dir) || fail 'cannot identify the worktree'
if [[ $worktree_git_directory == "$repo_git_directory" ]]; then
    fail 'WORKTREE must be a linked worktree'
fi

# symbolic-ref fails for a detached HEAD; neither that nor another branch is valid.
if ! current_ref=$(git -C "$worktree" symbolic-ref --quiet HEAD); then
    fail "expected branch $expected_branch"
fi
if [[ $current_ref != "refs/heads/$expected_branch" ]]; then
    fail "expected branch $expected_branch"
fi

assignment=$(cat)
if [[ ! $assignment =~ [^[:space:]] ]]; then
    fail 'task assignment is empty'
fi

# Feed the assignment as text, not as arguments that Pi could interpret as flags or files.
cd -- "$worktree"
exec pi \
    --print \
    --no-session \
    "${isolation[@]}" \
    --tools read,bash,edit,write \
    --append-system-prompt "$worker_prompt" \
    --model "$worker_model" \
    <<< "$assignment"
