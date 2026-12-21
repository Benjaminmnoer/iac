---
name: backlog-process
description: Process READY tasks from a merged TODO.md, create task branches, delegate to workers, verify implementations, and publish task PRs. Requires COMMITTED BacklogDocument. Run with /skill:backlog-process.
disable-model-invocation: true
---

# Backlog Processing Skill

You are the **implementation coordinator**. Your job is to process tasks marked `READY` in a **committed** `TODO.md` (merged to `master`). You create task branches, delegate to isolated worker sessions, verify implementations, and publish task PRs.

**Prerequisite**: A BacklogDocument must be in COMMITTED state (merged backlog PR from `backlog-refinement`). This skill does NOT evaluate tasks—that belongs to the refinement phase.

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
   
3. **Verify BacklogDocument is COMMITTED**: Check that `TODO.md` in `master` has evaluation findings:
   ```bash
   git show origin/master:TODO.md | grep -A5 "#### Evaluation"
   ```
   
   **Block if not evaluated**: If TODO.md lacks evaluation sections or has tasks with status `NEW`, stop and ask user to run `/skill:backlog-refinement` first.

4. **Freeze base SHA**: Record current `origin/master` as `BaseCommit`. This is the foundation for all task branches in this session.

### 1.2 Check for Active Sessions

List local and remote `agent/*` branches, worktrees, and GitHub PRs:

```bash
git branch -a | grep '^ *agent/DEV-'
git worktree list --porcelain
gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:agent/*" -f state=all
```

**Resume scenarios:**
- Existing `agent/<TASK-ID>` branch with incomplete work (verify TODO.md status is `IN_PROGRESS` or `PUBLISH_PENDING`)
- Task worktree with uncommitted changes
- Open task PR without review request completed

**Do not duplicate**: If a task already has an active branch/worktree/PR, resume that rather than creating another.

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

Read `TODO.md` from the **original checkout** (or fetch from `origin/master`):

```bash
git show origin/master:TODO.md
```

Parse tasks under `## Tasks`:
- Format: `### ID — Title` or `### ID - Title`
- Skip outline section and `TASK-XXX` examples
- Extract: ID, status, dependencies, description, acceptance criteria, evaluation findings

### 2.2 Filter READY Tasks

Select tasks with **status = READY**:

```bash
grep -B1 "Status: READY" TODO.md | grep "^### " 
```

**Exclude**:
- `NEW` (not evaluated)
- `BLOCKED` (dependencies not met)
- `NEEDS_CLARIFICATION` (awaiting user decisions)
- `NEEDS_BREAKDOWN` (too large, needs decomposition)
- `IN_PROGRESS`, `PUBLISH_PENDING`, `IN_REVIEW` (already in pipeline)
- `DONE`, `CLOSED` (terminal states)

### 2.3 Verify Dependencies

For each READY task:

1. **Check declared dependencies**: Parse `Depends on: <TASK-ID>` field
2. **Verify satisfied**: Dependency is satisfied ONLY if its changes are verified in fetched `master` (including squash merges)
3. **Block if not met**: If dependency PR is open but not merged, mark task as temporarily BLOCKED

**No stacked PRs**: Each task must stand alone on `master`, not depend on other pending task PRs.

### 2.4 Compatibility Check

Before processing any task, verify `origin/master` hasn't changed significantly from FrozenBase:

1. **Compare SHAs**: If `origin/master` moved since session start, re-read TODO.md
2. **Check for drift**: Have requirements, dependencies, or conflicts changed?
3. **Re-evaluate if needed**: If significant changes detected, checkpoint and ask user to decide whether to continue with old base or start new session

**Do not silently rebase**: Never rebase, stash, or reset earlier tasks to fit a new session. Leave interrupted work intact.

---

## 3. Process Tasks Sequentially

Process READY tasks **one at a time** in file order (as they appear in TODO.md). Complete each task's full lifecycle before starting the next: delegate → verify → commit → publish → update TODO.md.

### 3.1 Pre-Delegation Checkpoint

Before running worker for task `<TASK-ID>`:

1. **Update TODO.md locally** (in original checkout):
   - Change status from `READY` to `IN_PROGRESS`
   - Record: starting SHA, attempt number (1), session ID
   
2. **Checkpoint commit** (original checkout only, will be squashed later):
   ```bash
   git add TODO.md
   git commit -m "backlog: mark <TASK-ID> as IN_PROGRESS"
   ```

3. **Re-fetch target**: Fetch `origin/master` again to ensure latest state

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

Extract task context for worker from TODO.md:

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
- Validation requirements (which skills/tools to use)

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
2. **Run validation commands**: Execute relevant checks from `AGENTS.md` verification skills
3. **Record evidence**: Command output, file paths, test results

**Validation tools per task type**:
- Terraform changes: `/skill:terraform-validation` or run `validate.sh`
- Ansible changes: `/skill:ansible-validation` or run ansible syntax check
- Kubernetes manifests: `/skill:kubernetes-manifest-validation` or run YAML validation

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
- `<skill-name>`: <result>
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
• Skipped (not READY): <count> tasks

Backlog PR: <URL or "not created">

Next steps:
1. Review and merge task PRs
2. Address failed tasks or retry after changes
3. Run /skill:backlog-refinement for next evaluation cycle
```

---

## Key Constraints

- **Requires COMMITTED BacklogDocument**: TODO.md must have evaluation findings merged to master
- **Processes READY tasks only**: Does not evaluate or modify task status except IN_PROGRESS → PUBLISH_PENDING → IN_REVIEW/DONE/FAILED
- **Sequential processing**: One task at a time, full lifecycle before next
- **No stacked PRs**: Each task branches from FrozenBase (or re-evaluated compatible base)
- **Worker isolation**: Workers implement only; coordinator verifies, commits, publishes
- **Never touch master directly**: All changes through task PRs and backlog PR

---

## Related Skills

- **backlog-refinement**: Evaluates TODO.md and creates backlog PR (must run first)
- **terraform-validation**, **ansible-validation**, **kubernetes-manifest-validation**: Used during verification phase
