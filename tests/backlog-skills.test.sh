#!/usr/bin/env bash
# Offline checks for the commands coordinators are instructed to run. Never eval Markdown.
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

for skill in .agents/skills/backlog-{refinement,process}/SKILL.md docs/backlog-workflow.md; do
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

    # gh api defaults to POST with -f, and the GitHub head filter is an exact match.
    if grep '^gh api ' <<< "$commands" | grep -vF ' --method GET ' ||
       grep -E '^gh api .*head=.*\*' <<< "$commands"; then
        printf '%s: unsafe GitHub lookup\n' "$skill" >&2
        exit 1
    fi

    if [[ $skill == docs/backlog-workflow.md ]]; then
        # Open PRs and merged task PRs can outlive their Git refs.
        require_command 'gh api --paginate --method GET "repos/$slug/pulls" -f state=all'
        require_command 'startswith("backlog/")'
        require_command 'startswith("agent/")'
        continue
    fi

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
    if [[ $skill == .agents/skills/backlog-process/SKILL.md ]]; then
        require_command 'gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:agent/$taskId" -f state=all'
        require_command 'gh api --paginate --method GET "repos/$slug/issues/$prNumber/comments"'
        require_command 'gh pr create --repo "$slug" --base master --head "agent/$taskId"'
        require_command 'git -C "$coordination_worktree" add -- TODO.md docs/TODO-archive.md'
        require_command 'worktree add -b "agent/$taskId" "$task_worktree" "$baseCommit"'
        require_command 'bash "$repo/.agents/skills/backlog-process/run-worker.sh" --check-model'
    fi

    # The caller may have master or an unrelated feature branch checked out.
    if grep -E '^git .*\b(add|commit|push) ' <<< "$commands" | grep -Ev '^git -C "\$(coordination_worktree|task_worktree)" |^git -C "\$repo" worktree add '; then
        printf '%s: Git write outside an explicit managed worktree\n' "$skill" >&2
        exit 1
    fi
done

# Check the handoff contract, not the prose around it. A field added during
# refinement must reach the assignment, not just the human-facing guide.
process=.agents/skills/backlog-process
for template in .agents/skills/backlog-refinement/SKILL.md "$process/SKILL.md" docs/backlog-workflow.md; do
    handoff=$(awk '
        /^#### Evaluation( Findings)?$/ { fields = 1 }
        fields && /^```$/ { exit }
        fields && /^\*\*/ { print }
    ' "$template")
    for field in 'User decision' 'Architecture analysis' 'Implementation plan' 'Reference implementation' \
                 'Expected files' Constraints 'Out of scope' 'Verification plan'; do
        if ! grep -Fq "**$field**:" <<< "$handoff"; then
            printf '%s: missing handoff field: %s\n' "$template" "$field" >&2
            exit 1
        fi
    done
done

# Every worker failure reason needs an explicit coordinator decision.
for reason in implementation architecture context decision prerequisite; do
    if ! grep -F '**Reason**:' "$process/worker.md" | grep -qw "$reason" ||
       ! grep -Fq "| \`$reason\` |" "$process/SKILL.md"; then
        printf 'Missing worker/coordinator handling for %s\n' "$reason" >&2
        exit 1
    fi
done
printf 'Backlog skill command and handoff checks passed\n'
