#!/usr/bin/env bash
# Offline checks for the commands coordinators are instructed to run. Never eval Markdown.
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

for phase in refinement process; do
    skill=".agents/skills/backlog-$phase/SKILL.md"
    commands=$(awk '
        /^[[:space:]]*```bash$/ { code = 1; next }
        /^[[:space:]]*```$/ { code = 0 }
        code { sub(/^[[:space:]]+/, ""); print }
    ' "$skill")
    bash -n <<< "$commands"

    require_command() {
        if ! grep -Fq -- "$1" <<< "$commands"; then
            printf '%s: missing command: %s\n' "$skill" "$1" >&2
            exit 1
        fi
    }

    require_command 'for-each-ref'
    require_command 'refs/heads/backlog/'
    require_command 'refs/remotes/origin/backlog/'
    require_command 'worktree add -b "backlog/$sessionId" "$coordination_worktree" "$baseCommit"'
    require_command 'git -C "$coordination_worktree" add -- TODO.md'
    require_command 'git -C "$coordination_worktree" commit '
    require_command 'git -C "$coordination_worktree" diff --name-only "$baseCommit" HEAD'
    require_command 'git -C "$coordination_worktree" push origin "refs/heads/backlog/$sessionId:refs/heads/backlog/$sessionId"'
    require_command 'gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:backlog/$sessionId" -f state=all'
    require_command 'gh pr create --repo "$slug" --base master --head "backlog/$sessionId"'
    if [[ $phase == process ]]; then
        require_command 'gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:agent/$taskId" -f state=all'
        require_command 'gh api --paginate --method GET "repos/$slug/issues/$prNumber/comments"'
        require_command 'gh pr create --repo "$slug" --base master --head "agent/$taskId"'
        require_command 'git -C "$coordination_worktree" add -- TODO.md docs/TODO-archive.md'
        require_command 'worktree add -b "agent/$taskId" "$task_worktree" "$baseCommit"'
    fi

    # gh api defaults to POST with -f, and the GitHub head filter is an exact match.
    if grep '^gh api ' <<< "$commands" | grep -vF ' --method GET ' ||
       grep -E '^gh api .*head=.*\*' <<< "$commands"; then
        printf '%s: unsafe GitHub lookup\n' "$skill" >&2
        exit 1
    fi

    # The caller may have master or an unrelated feature branch checked out.
    if grep -E '^git .*\b(add|commit|push) ' <<< "$commands" | grep -Ev '^git -C "\$(coordination_worktree|task_worktree)" |^git -C "\$repo" worktree add '; then
        printf '%s: Git write outside an explicit managed worktree\n' "$skill" >&2
        exit 1
    fi
done
printf 'Backlog skill command checks passed\n'
