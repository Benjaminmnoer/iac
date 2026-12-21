---
name: backlog-process
description: Implement independently evaluated READY tasks from origin/master, verify worker changes and publish task PRs. Run with /skill:backlog-process.
disable-model-invocation: true
---

# Backlog Processing Skill

You are the **implementation coordinator**. Your job is to process tasks marked `READY` in a **committed** `TODO.md` (merged to `master`). You create task branches, delegate to isolated worker sessions, verify implementations, and publish task PRs.

**Eligibility is per task.** Only start work whose current evaluation and `READY` status are both merged to `master`. Skip unrelated `NEW` and `NEEDS_REVIEW` entries without blocking eligible tasks. Never perform refinement or promote an entry here.

Follow `AGENTS.md` in every phase. Never push to `master`, force-push, deploy, approve, merge, close, or automatically respond to reviews. Leave all PRs for the user to review manually.

---

## 1. Start or Resume a Session

### 1.1 Verify Environment

1. **Start from root checkout**: Work from the original repository root (not a task worktree). Check:
   - Git status clean (no uncommitted changes)
   - Git identity configured
   - GitHub CLI (`gh`) authenticated
   - `origin` remote points to correct repository

2. **Fetch and verify default branch**:
   ```bash
   git fetch origin master
   ```
   
3. **Freeze the fetched base** for a new session and verify its backlog exists:
   ```bash
   baseCommit=$(git rev-parse --verify origin/master)
   git show "$baseCommit:TODO.md"
   ```
   Stop if the fetch or either read fails. Never substitute a local edit or an open refinement PR. On resume, keep the recorded base and check compatibility with the fetched target.

### 1.2 Check for Active Sessions

List local and remote `agent/*` branches, worktrees, and GitHub PRs:

```bash
git for-each-ref --format='%(refname:short)' refs/heads/agent/ refs/remotes/origin/agent/
git worktree list --porcelain
# For each task ID, regardless of category:
gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:agent/$taskId" -f state=all
```

**Resume scenarios:**
- Existing `agent/<TASK-ID>` branch with incomplete work (verify TODO.md status is `IN_PROGRESS` or `PUBLISH_PENDING`)
- Task worktree with uncommitted changes
- Open task PR without review request completed

**Do not duplicate**: Reconcile an existing branch, worktree or PR with the recorded task and merged requirements before resuming. Never resume implementation for `NEW` or `NEEDS_REVIEW`. If ownership or remote state is unclear, preserve the work and skip that task.

### 1.3 Generate Session ID

Use timestamp format (e.g., `20261221`). Check for collisions with existing session branches. Add counter suffix if needed (`20261221-1`).

Record session metadata:
```
Session ID: <session-id>
Base commit: <baseCommit>
Start time: <ISO timestamp>
TODO.md SHA: <sha from master>
```

---

## 2. Identify READY Tasks

### 2.1 Parse TODO.md

Read the frozen `TODO.md` from section 1.1. Parse only the `## Tasks` section, in file order. Each task ends at the next task or higher-level heading. Match status metadata and evaluation evidence **within that task**, not across the document.
- Format: `### ID — Title` or `### ID - Title`
- Skip outline section and `TASK-XXX` examples
- Extract: ID, status, dependencies, description, acceptance criteria, evaluation findings

### 2.2 Filter READY Tasks

Apply these decisions independently to each entry:

| Task status | Action |
| --- | --- |
| `READY` | Require a unique valid ID, description, testable criteria and its own nonempty, current `#### Evaluation`. Then check dependencies and compatibility below. |
| `NEW`, `NEEDS_REVIEW` | Skip unchanged and suggest refinement. Prior or historical evaluations cannot override the status. |
| `BLOCKED`, `NEEDS_CLARIFICATION`, `NEEDS_BREAKDOWN` | Skip until resolved by refinement. |
| `IN_PROGRESS`, `PUBLISH_PENDING`, `IN_REVIEW` | Reconcile existing work only. Never start a duplicate. |
| `FAILED`, `DONE`, `CLOSED` | Do not start or automatically retry. |

Skip and report malformed, duplicate, missing-status or stale entries, including `READY` with only `#### Evaluation history`. Do not borrow findings from another task. Continue with unrelated candidates. If nothing qualifies and there is no existing work to reconcile, report the reasons and stop without creating branches, worktrees, workers or PRs. Recommend `/skill:backlog-refinement` for pending evaluations.

### 2.3 Verify Dependencies

For each READY task:

1. Read all comma-separated `Depends on` IDs (`None` means no dependencies). Check the active backlog and `docs/TODO-archive.md` if present at the same fetched commit.
2. Verify each prerequisite's required changes in fetched `master`, including squash merges. A status or open PR is not proof.
3. Skip and report the affected task if a dependency is missing, cyclic, `NEW`, `NEEDS_REVIEW` or otherwise unsatisfied, or if work conflicts with another task or PR. Do not rewrite skipped entries or block unrelated work.

**No stacked PRs**: Each task must stand alone on `master`, not depend on other pending task PRs.

### 2.4 Compatibility Check

Before each delegation (including corrections) and publication, fetch `origin/master` again. Compare the selected entry against the frozen assignment and repeat the dependency and conflict checks. An unrelated addition or revision alone does not invalidate this task.

If the selected task is no longer authorized, its requirements or evaluation changed, or its base is incompatible, pause that task, preserve its work and report why. Do not implement from stale instructions. Consider newly eligible tasks in a new session, not against an older base.

**Do not silently rebase**: Never rebase, stash, or reset earlier tasks to fit a new session. Leave interrupted work intact.

---

## 3. Process Tasks Sequentially

Process only the eligible `READY` tasks from section 2, **one at a time** in file order. Complete each task's full lifecycle before starting the next: delegate → verify → commit → publish → update TODO.md.

### 3.1 Pre-Delegation Checkpoint

Before starting task `<TASK-ID>`, complete sections 2.2–2.4. Use the merged task definition, not an unmerged local version. Preserve all unrelated entries.

1. **Update TODO.md locally** (in original checkout):
   - Change status from `READY` to `IN_PROGRESS`
   - Record: starting SHA, attempt number (1), session ID
   
2. **Checkpoint commit** (original checkout only, will be squashed later):
   ```bash
   git add TODO.md
   git commit -m "backlog: mark <TASK-ID> as IN_PROGRESS"
   ```

3. **Confirm compatibility** again before launching the worker (section 2.4).

---

## 4. Delegate to Worker

### 4.1 Create Task Branch and Worktree

Create task branch from **FrozenBase** (not current HEAD):

```bash
git worktree add -b "agent/$taskId" "$repo.backlog-worktrees/agent/$taskId" "$baseCommit"
```

**Worktree location**: All worktrees are siblings of original checkout under `$repo.backlog-worktrees/`.

**Reuse if exists**: If interrupted, reuse attributed branch/worktree rather than creating another:
- Branch at recorded base without worktree: attach without `-b` (verify path unused)
- Clean uncommitted branch in later session: can fast-forward to new frozen base only if no task commits
- Earlier worktree with edits: ask user to reconcile, don't discard or duplicate

### 4.2 Prepare Assignment Document

Extract only the selected task's current, approved context from the frozen `TODO.md`. Exclude superseded evaluation history:

```markdown
<Task ID> — <Title>

#### Description
<preserved description>

#### Acceptance Criteria
<preserved criteria>

#### Evaluation Findings
<architecture analysis, implementation plan, constraints, validation requirements>
```

**Include**:
- Task ID, title, description, acceptance criteria
- Constraints from evaluation findings
- Relevant code paths or architectural patterns identified
- Validation requirements (which test commands to run)

**Do NOT include**:
- Other tasks or full backlog
- GitHub PR data or credentials
- Implementation details not in original task

### 4.3 Launch Worker

Use `run-worker.sh` from the **original checkout**, passing only task-specific data on stdin:

```bash
bash "$repo/.agents/skills/backlog-process/run-worker.sh" \
  "$repo" \
  "$repo.backlog-worktrees/agent/$taskId" \
  "$taskId" \
  <<'ASSIGNMENT'
<task assignment>
ASSIGNMENT
```

**Launcher blocks** until Pi worker exits. Do not start a second worker while one may still be running—verify after interruption.

**Successful exit ≠ completed work**: Verify actual task completion in section 5.

### 4.4 Handle Corrections

If verification fails but is correctable:

1. **Allow max 2 correction passes per task**
2. **Checkpoint attempt count** before each launch
3. **Launch fresh worker** in same worktree with specific verification findings added to assignment
4. **Include original work**: Worker should address findings without discarding earlier work

For unresolved failures after corrections: preserve worktree, mark `FAILED` with reasons, stop and await explicit user direction.

---

## 5. Verify Implementation

### 5.1 Inspect Worktree

After worker returns, inspect the task worktree:

```bash
cd "$repo.backlog-worktrees/agent/$taskId"
git status
git diff
git diff --cached
ls -la (check for untracked files)
```

**Confirm**:
- ✅ No unauthorized staging (worker should NOT stage changes)
- ✅ No commits created by worker (coordinator commits only)
- ✅ No TODO.md or backlog edits in task worktree
- ✅ Changes are scoped to the task only (no unrelated modifications)
- ✅ Untracked files are expected artifacts (not secrets, credentials, temp files)

### 5.2 Validate Against Acceptance Criteria

For each acceptance criterion:

1. **Inspect code**: Read modified files to verify criterion is addressed
2. **Run validation commands**: Run the `tests/` scripts listed in `AGENTS.md` directly from the task worktree root.
3. **Record evidence**: Command output, file paths, test results

**Don't treat missing checks as passes**: If a validation cannot run (tool missing, credential unavailable), report the blocker.

### 5.3 Verification Report Format

Document results:

```markdown
#### Implementation

**Status**: complete / incomplete / blocked

**Changes**:
- <file>: <what changed and why>
- <file>: <what changed and why>

**Acceptance Criteria Results**:
- ✅ Criterion 1: <evidence>
- ✅ Criterion 2: <evidence>
- ❌ Criterion 3: <reason for failure, if any>

**Validation**:
- Command: `<command>`
- Result: `exit code 0` / `exit code 1`
- Output: <truncated output or error message>

**Limitations/Blockers**:
<anything coordinator needs to know>
```

---

## 6. Commit and Publish

### 6.1 Stage Task Files

Stage **explicit task paths only** (not `.` or wildcards):

```bash
cd "$repo.backlog-worktrees/agent/$taskId"
git add <specific-file-1> <specific-file-2>
git diff --cached  # review staged changes
```

**Verify staged diff** contains only authorized task changes. Reject if:
- TODO.md is staged (coordinator manages that)
- Unrelated files included
- Secrets or credentials exposed

### 6.2 Checkpoint Commit Intent

Before committing, checkpoint passed checks and intent:

```markdown
## Verification Complete for <TASK-ID>

Staged files: <list>
Acceptance criteria: <passed/failed summary>
Validation: <tools run and results>
Ready to commit: yes/no
```

### 6.3 Create Commit

Commit with descriptive message including task ID:

```bash
git commit -m "<TASK-ID>: <concise description of change>"
```

**Example**:
```
DEV-002: add validation scripts for terraform, ansible, kubernetes
```

**Verify commit contains only authorized changes**:
```bash
git show --name-only HEAD
```

### 6.4 Update TODO.md (Original Checkout)

In the **original checkout** (not task worktree):

1. Change status from `IN_PROGRESS` to `PUBLISH_PENDING`
2. Record: implementation SHA, commit message summary, validation results
3. Commit TODO.md separately:
   ```bash
   git add TODO.md
   git commit -m "backlog: mark <TASK-ID> as PUBLISH_PENDING"
   ```

### 6.5 Push Task Branch

Push `agent/<TASK-ID>` branch to remote:

```bash
git push origin "refs/heads/agent/$taskId:refs/heads/agent/$taskId"
```

- Skip if remote HEAD already equals verified SHA
- Stop on unexpected divergence (ask user)

### 6.6 Look Up Existing PR

Before creating PR, search for existing ones with exact head:

```bash
gh api --paginate "repos/$slug/pulls" -f head="$owner:agent/$taskId" -f state=all
```

**If found**: Reuse existing PR, update description if needed  
**If not found**: Create new non-draft PR

### 6.7 Create Task PR (if needed)

**Title format**: `<TASK-ID>: <task title>`

**Body format**:
```markdown
## Implementation of <TASK-ID>

### Objective
<brief objective from task description>

### Changes
<list of files changed with summary>

### Acceptance Criteria

- [x] Criterion 1
  **Evidence**: <validation result or test output>
  
- [x] Criterion 2
  **Evidence**: <validation result or test output>

### Validation Results

**Tools used**:
- `<test command>`: <result>
- Manual checks: <result>

**Exit codes**: All validations passed (exit code 0)

### Limitations

<known limitations, assumptions, or follow-up items>

### Related

Task tracking: TODO.md in master branch
```

### 6.8 Request Codex Review

Before posting review request, read **all** existing PR comments:

```bash
gh api --paginate "repos/$slug/issues/$prNumber/comments"
```

**Match entire body `@codex review`**:
- If exact match found: reuse existing comment URL, mark as `IN_REVIEW`
- If no match and no prior request: post exactly `@codex review`

```bash
gh pr comment "$prNumber" --repo "$slug" --body '@codex review'
```

**Verify comment posted**: Read back comments to confirm exact body exists, record URL, set status to `IN_REVIEW`.

**Do not wait for or act on Codex feedback**. Leave review for user.

**Handle uncertainty**: If GitHub rejected write or result uncertain, record as `pending` for retry. If interrupted, keep `unconfirmed` and ask user before reposting.

### 6.9 Update TODO.md Final Status

In **original checkout**, update task status:

- Change from `PUBLISH_PENDING` to `IN_REVIEW`
- Record PR URL, review request status
- Commit TODO.md changes

**Do NOT merge TODO.md commits yet**: Accumulate all task completions, then publish a single backlog PR at session end.

---

## 7. Handle Failed Tasks

If implementation or verification fails after max correction passes:

1. **Preserve worktree**: Do not delete or reset
2. **Mark as FAILED** in TODO.md with reasons
3. **Optionally push branch and create PR** (for user to inspect code)
4. **Continue with other tasks**: Don't let one failure block unrelated work
5. **Await explicit user direction** before retrying

---

## 8. Finish Session

### 8.1 Final TODO.md Update

After processing all READY tasks (or hitting blockers):

1. **Update TODO.md** in original checkout with final status of all processed tasks
2. **Move completed tasks to archive**: For tasks with `DONE` status (merged PRs), move entire task entry to `docs/TODO-archive.md`:
   ```markdown
   ## Archived Tasks
   
   ### <TASK-ID> — <Title>
   <full task content including evaluation and implementation>
   **Archived**: <date>
   **PR**: <URL>
   ```

3. **Commit TODO.md changes** with summary message:
   ```bash
   git commit -m "backlog: complete session <session-id>, processed <count> tasks"
   ```

### 8.2 Push Backlog Updates

Push TODO.md changes to a new or existing backlog branch:

```bash
git push origin "refs/heads/backlog/$sessionId:refs/heads/backlog/$sessionId"
```

Create or update backlog PR (similar to refinement skill but with implementation results).

### 8.3 Worktree Cleanup

**Remove task worktrees ONLY after**:
1. Corresponding PR is merged (`DONE` status)
2. Worktree is clean (including untracked/ignored files)
3. HEAD is accounted for by merged PR's head or fetched remote

**Safe removal**:
```bash
git worktree remove "$repo.backlog-worktrees/agent/$taskId"
```

**Do NOT use force**. Leave all other worktrees and branches alone.

### 8.4 Session Summary Report

Output completion summary:

```
✅ Backlog Processing Complete

Session ID: <session-id>
Base commit: <baseCommit>
Tasks processed: <count>

Results:
• Completed → IN_REVIEW: <count> tasks
  - <TASK-ID>: <PR URL>
  - <TASK-ID>: <PR URL>
• Failed: <count> tasks
  - <TASK-ID>: <reason>
• Skipped: <count> tasks (list IDs and reasons, including pending reassessments)

Backlog PR: <URL or "not created">

Next steps:
1. Review and merge task PRs
2. Address failed tasks or retry after changes
3. Run /skill:backlog-refinement for next evaluation cycle
```

---

## Key Constraints

- **Per-task eligibility**: Start only evaluated `READY` entries from `origin/master`. Leave skipped entries unchanged.
- **Sequential processing**: One task at a time, full lifecycle before next
- **No stacked PRs**: Each task branches from FrozenBase (or re-evaluated compatible base)
- **Worker isolation**: Workers implement only; coordinator verifies, commits, publishes
- **Never touch master directly**: All changes through task PRs and backlog PR

---

## Related Skills

- **backlog-refinement**: Evaluates or reassesses tasks before they can become `READY`.
