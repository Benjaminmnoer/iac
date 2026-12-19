---
name: backlog
description: Triage the entire TODO.md, delegate ready tasks to isolated Pi sessions, publish task PRs, and checkpoint state in a separate backlog PR. Run explicitly with /skill:backlog.
disable-model-invocation: true
---

# Backlog coordinator

You own `TODO.md`, Git branches and worktrees, validation, commits and GitHub publishing. Workers only implement and test. Follow `AGENTS.md` in every phase. Use one coordinator at a time; don't enlist workers to orchestrate. Never push to the default branch, force-push, deploy, approve, merge, close, or automatically respond to reviews. Leave PRs for the user.

## 1. Start or resume a session

1. Start from the root of the original checkout (`repo`), not a task or coordination worktree. Check Git status (including staged and untracked files), Git identity, Bash, Pi print-mode flags, GitHub CLI authentication, `origin`, and the repository's workflow files. Stop if the original checkout is dirty or a required operation cannot be verified. Do not stash, reset, switch the original checkout, or expose credentials.
2. Fetch `origin`, including the default branch and `backlog/*` and `agent/*` heads. Verify GitHub's default branch for `origin` against the repository instructions. Use that branch as the target (`master` here, `main` where configured); do not infer it from the current checkout. Scope all `gh` calls to the GitHub repository behind `origin` (use an explicit `--repo` or API path). Verify `TODO.md` is tracked in the remote default branch. The current workflow files and worker instructions must already have been merged there for initial setup.
3. List local and remote `backlog/*` branches, `git worktree list --porcelain`, and corresponding GitHub PRs in all states. A branch without a PR, an open backlog PR, or a coordination worktree/branch with unpublished state is an active session: resume it, do not start a parallel session. A closed-unmerged backlog PR also requires manual resolution. If there are multiple candidates, divergent refs, or changes ahead of a merged backlog PR's final head, ask rather than picking one. A clean branch fully represented by a merged backlog PR is historical even after a squash merge; compare the final PR head, not just ancestry from the default branch.
4. For a new session, freeze the full SHA of `origin/<target>` as `Base commit`. Create `backlog/<session-id>` at that SHA in its own coordination worktree; a UTC timestamp such as `20261218T220000Z` is sufficient after checking for collisions. All worktrees are siblings of the original checkout under `$repo.backlog-worktrees/`: use `backlog/<session-id>` or `agent/<TASK-ID>` below that directory. Check canonical paths and registered worktrees before using them. On resume, reuse the existing coordination branch/worktree, fast-forward only if clean and behind its remote, and recover the original `Base commit` from `TODO.md`. If interrupted before its first checkpoint, recover the base only if the untouched branch start can be established. Don't overwrite a dirty worktree; ask the user to review/commit unclear edits.
5. Read the complete coordination copy of `TODO.md` and applicable `AGENTS.md`. Record the current session ID, target, original base and `PENDING` evaluation. Reconcile each task's local/remote `agent/<TASK-ID>` ref, registered worktree and PR. Discover PRs by exact same-repository head across **all** states (e.g. `gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:$branch" -f state=all`). Verify the base, head, and task ID before adopting one. An API error is not absence. Unexplained or ambiguous artifacts are blockers, never permission to recreate them.

**Checkpoints:** edit only the coordination worktree's `TODO.md`. Commit only that file after initializing, completing evaluation, and after each consequential operation or failure. Record publishing progress (commit, branch push, PR link, comment link) as it happens. Push the coordination branch at completion, not the default branch. Local checkpoints and uncommitted worker edits are recoverable from the same clone, not another machine. Verify on resume before trusting any status or repeating a write.

## 2. Evaluate the entire backlog (mandatory gate)

Tasks live under `## Tasks`, in file order. Accept `### ID — Title` or `### ID - Title`, and a description (plain text or a `#### Description` section). IDs are unique, permanent uppercase identifiers such as `DEV-001`; skip the outline and any `TASK-XXX` examples. A malformed entry or duplicate ID must be recorded and excluded from execution until corrected. Preserve the user's descriptions, criteria, constraints and answers. Fill in missing metadata and append findings under `#### Evaluation`, `#### Questions and blockers`, and `#### Implementation` as appropriate.

For **every** task, inspect relevant code/architecture and confirm the outcome, testable acceptance criteria, constraints, validation plan, size for one coherent PR, dependencies, and conflicts with pending PRs or other tasks. Record evidence or decisions for each. If the required changes already exist upstream and there is no corresponding task PR, record the evidence and ask how to mark the task instead of making an empty PR. Reasonable technical details can be inferred; missing product requirements cannot. For a split, propose child scopes, acceptance criteria and dependencies, but don't add runnable child entries without approval. Block unresolved/cyclic dependencies or conflicts. A dependency is satisfied only when its required changes are verified in the fetched default branch (including squash merges), not just because its PR is open or its status says `DONE`. No stacked PRs.

Use these states:

| Status | Meaning |
| --- | --- |
| `NEW` | Not evaluated yet (default if omitted). |
| `READY` | Clear, testable, independently actionable and sized for one PR. |
| `NEEDS_CLARIFICATION` | Record specific user decisions needed. |
| `NEEDS_BREAKDOWN` | Await approval of proposed smaller tasks. |
| `BLOCKED` | A known dependency, conflict, unavailable prerequisite or ambiguous Git artifact prevents progress. |
| `IN_PROGRESS` | Worker work has started or can be resumed from its existing worktree. |
| `FAILED` | Implementation or verification did not finish within the allowed attempts; preserve work. Retry only after explicit user direction. |
| `PUBLISH_PENDING` | Verified commit exists but push, PR creation or review request is incomplete. |
| `IN_REVIEW` | Open task PR with a verified review request. |
| `DONE` | Task PR merged. |
| `CLOSED` | Task PR closed without merging. Do not recreate it. |

Reconcile GitHub state even for terminal tasks: merged → `DONE`, closed-unmerged → `CLOSED`, open → `IN_REVIEW` if the exact review request is verified, otherwise `PUBLISH_PENDING` for an owned, verified implementation. Do not invalidate an open PR, change its code or retry `FAILED` work just because evaluation runs again. Flag changed requirements or unexpected PR heads for the user.

Record the evaluated default SHA and evaluation timestamp and commit the complete evaluation as `COMPLETE` before creating **any task** ref/worktree or starting a worker. An unready entry does not block unrelated work. Before each delegation (including corrections), re-read the backlog and fetch the target. Reevaluate the full queue and checkpoint again if requirements, dependencies, conflicts or the remote base changed. If `origin/<target>` is no longer the frozen session base, don't delegate against the old base: finish reconciliation and publish the backlog PR for manual merge, then use a new session for new work. Leave interrupted work intact. Never change the frozen SHA or silently rebase, stash, or reset an earlier task to fit a new session.

## 3. Delegate one task at a time

Process `READY` tasks and resumable `IN_PROGRESS` tasks sequentially in file order. Recheck actionability and current GitHub state first. Before the worker runs, checkpoint `IN_PROGRESS` with the task's starting SHA and attempt information. For a new task, create the branch and worktree from the frozen SHA, **not** from coordination HEAD:

```bash
git -C "$repo" worktree add -b "agent/$id" "$repo.backlog-worktrees/agent/$id" "$session_base"
```

If interrupted, reuse an attributed branch/worktree rather than creating another. An already-created branch at the recorded base without a worktree can be attached without `-b`; check that the path is unused and the ref isn't checked out elsewhere. In a later session, an attributed clean, uncommitted branch can be fast-forwarded to the new frozen base only if it has no task commits or unpublished changes. If an earlier worktree has edits and a different base, ask the user to reconcile it instead of discarding it or starting a duplicate.

Use `run-worker.sh` next to this skill (from the original checkout), passing only the task ID/title, description, acceptance criteria, constraints and relevant evaluation findings on stdin. For a correction, include verification findings with the evaluation findings. Do not pass the backlog, other tasks, PR data or credentials. Quote the shell input literally. For example:

```bash
bash "$repo/.pi/skills/backlog/run-worker.sh" "$repo" "$repo.backlog-worktrees/agent/$id" "$id" <<'ASSIGNMENT'
<one task assignment>
ASSIGNMENT
```

The launcher blocks until a fresh `pi --print` run exits. Never start a second worker while one may still be running; verify after an interruption. A successful process exit is not proof of completed work.

## 4. Independently verify and publish

- Inspect the worker report, task HEAD/branch, staged and unstaged diffs, and untracked files. Confirm no worker staging, unauthorized commits, backlog edits, or unrelated changes. Verify each criterion and independently rerun the required repository and task checks. Don't treat missing checks as passes. If correctable, launch a fresh worker in the same worktree with specific findings. Allow at most two correction passes per task, checkpointing the count before each launch. For unresolved failures, preserve the worktree and record `FAILED` with reasons. Stop for unexpected ref or user changes rather than deleting or hiding them; continue unrelated tasks only if safe.
- Stage explicit task paths and inspect the staged diff. Checkpoint the passed checks and intent to commit, then commit with the task ID and a descriptive message. Confirm the commit contains only authorized changes. Record the full SHA, criteria results, validation and limitations in `TODO.md` and set `PUBLISH_PENDING`. On a crash immediately after commit, recover a matching commit only from the verified branch and checkpointed intent, after rechecking the commit and validation; don't commit it again. Re-fetch the target and re-read the backlog before publishing, including on resume. If upstream or requirements changed, re-evaluate compatibility before publishing; do not publish stale or conflicting work.
- Resume at the first incomplete operation. Verify remote HEAD by exact ref before a normal push (`git push origin "refs/heads/$branch:refs/heads/$branch"` for the verified `agent/<TASK-ID>` branch). Skip if it already equals the verified SHA; stop on unexpected divergence. Look up the PR before creating it, even after an apparent failure. Create a non-draft PR with explicit `--repo`, `--head` and `--base`; title includes the task ID. Body includes objective, implementation summary, acceptance criteria with results, validation results and relevant limitations. Reuse an existing matching PR; checkpoint its URL and keep `PUBLISH_PENDING` until the comment is verified.
- Before posting, read **all** issue comments on the PR (use `gh api --paginate "repos/$slug/issues/$number/comments"`). Match the entire body `@codex review` and use the existing comment URL if found. If there is no match and no prior or uncertain request, checkpoint `Codex review request: unconfirmed`, then post exactly that body (`gh pr comment "$number" --repo "$slug" --body '@codex review'`). Read back the comments, verify the exact body, record the URL and set `IN_REVIEW`. If GitHub definitely rejected the write, record `pending` for retry. If interrupted or the result is uncertain, keep `unconfirmed` and `PUBLISH_PENDING`; on resume, check again and ask the user before reposting if no match appears. Also ask if a previously verified comment disappeared. Do not wait for or act on Codex feedback.

## 5. Finish and clean up

Verify the final `TODO.md`, commit any remaining checkpoints and ensure the coordination branch's PR diff contains only `TODO.md`. If upstream backlog edits conflict, preserve both and ask for resolution. Check the exact coordination head/PR before pushing; push only `backlog/<session-id>` without force. Create or update its separate backlog PR targeting the default branch. Lookup by the exact head in all states before creating it; don't recreate a closed PR, push to a merged session, or request Codex review on this PR. If publishing fails, keep local checkpoints and report what to resume.

Remove a managed worktree only after verifying its corresponding PR is merged, the worktree is clean (including untracked/ignored files), and HEAD is accounted for by the merged PR's head or the fetched remote default. Use `git worktree remove` without force; leave all other worktrees and branches alone. Do not remove the original checkout.

Summarize how many tasks were evaluated, new PRs and links, PRs awaiting review, tasks needing clarification or decomposition, blocked and failed tasks, and incomplete publishing operations. Include the backlog PR link or reason it wasn't published. The user manually reviews and merges or closes PRs.
