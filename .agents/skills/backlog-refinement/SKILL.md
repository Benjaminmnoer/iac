---
name: backlog-refinement
description: Evaluate new tasks and reassess changed tasks in TODO.md, then propose backlog updates for review without implementing tasks. Run with /skill:backlog-refinement.
disable-model-invocation: true
---

# Backlog Refinement Skill

You are the **evaluation coordinator**. Your job is to analyze the entire `TODO.md`, add evaluation findings to each task, and commit the results to a separate backlog PR for user review. You do **NOT** implement tasks, create task branches, or start worker sessions—that belongs to `backlog-process`.

Follow `AGENTS.md` in every phase. Never push to `master`, force-push, deploy, approve, merge, close, or automatically respond to reviews. Leave all PRs for the user to review manually.

---

## 1. Start or Resume a Session

### 1.1 Verify Environment

1. **Start from root checkout**: Work from the original repository root (not a task worktree). Check:
   - Git status (staged, unstaged, untracked files)
   - Git identity configured
   - GitHub CLI (`gh`) authenticated
   - `origin` remote points to correct repository
   
2. **Stop if dirty**: Do not proceed if the original checkout has uncommitted changes. Do not stash, reset, or switch the original checkout.

3. **Fetch and verify**: Fetch `origin` including `backlog/*` and `agent/*` heads. Verify GitHub's default branch (`master` here). Confirm `TODO.md` is tracked in the remote default branch.

4. **Scope all `gh` calls**: Use explicit `--repo` flag or API path targeting the repository behind `origin`.

### 1.2 Check for Active Sessions

List local and remote `backlog/*` branches, `git worktree list --porcelain`, and GitHub PRs in all states:

```bash
git branch -a | grep '^ *backlog/'
git worktree list --porcelain
gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:backlog/*" -f state=all
```

**Active session indicators:**
- A `backlog/*` branch without a PR
- An open backlog PR with uncommitted changes in its worktree
- A coordination worktree with unpublished state

**Resume if active**: If any exist, resume that session—do not start a parallel one.

**Blockers requiring manual resolution:**
- Multiple candidate sessions
- Divergent refs or changes ahead of a merged backlog PR's final head
- Closed-unmerged backlog PR

Ask the user rather than picking one arbitrarily.

### 1.3 Create New Session (if none active)

1. **Freeze base SHA**: Record `git rev-parse origin/master` as `BaseCommit`.

2. **Generate session ID**: Use timestamp format (e.g., `20261221`). Check for collisions with existing `backlog/*` branches. Add counter suffix if needed (`20261221-1`).

3. **Create coordination worktree**:
   ```bash
   git worktree add -b "backlog/$sessionId" "$repo.backlog-worktrees/backlog/$sessionId" "$baseCommit"
   ```
   
   Worktrees are siblings of original checkout under `$repo.backlog-worktrees/`. Verify canonical paths and registered worktrees before use.

4. **Copy TODO.md**: Read `TODO.md` from the coordination worktree (starts identical to base).

---

## 2. Evaluate the Entire Backlog

Tasks live under `## Tasks` in file order. Parse `### ID — Title` or `### ID - Title` headings followed by description. IDs are unique, permanent uppercase identifiers (e.g., `DEV-001`). Skip the outline section and any `TASK-XXX` examples.

### 2.1 Validation Rules

**Skip malformed entries**: Record in a `## Evaluation Issues` section:
- Duplicate IDs
- Missing ID or title
- Malformed heading syntax
- Empty descriptions with no acceptance criteria

**Preserve user content**: Keep original descriptions, criteria, constraints, and any existing evaluation findings intact.

### 2.2 Evaluate Each Task

Inspect the whole backlog for dependencies and conflicts. Preserve `IN_PROGRESS`, `PUBLISH_PENDING`, `IN_REVIEW`, `FAILED`, `DONE` and `CLOSED` entries and flag concerns for the user rather than resetting them. For every other valid task, inspect the relevant code and record findings under `#### Evaluation` and `#### Questions and blockers`.

**Required analysis:**
1. **Outcome clarity**: Is the desired state well-defined?
2. **Acceptance criteria**: Are they testable, measurable, non-ambiguous?
3. **Constraints**: Technical, security, or dependency constraints documented?
4. **Validation plan**: How will success be verified (see the test commands in `AGENTS.md`)?
5. **Size**: Can this fit in one coherent PR?
6. **Dependencies**: List other tasks it depends on; verify they exist and aren't cyclic
7. **Conflicts**: Check for conflicts with pending PRs or other tasks

**Record evidence**: For each finding, cite specific files, lines, or architectural patterns from the repository.

**Technical inference allowed**: Reasonable technical details can be inferred (e.g., file locations, tool choices).

**Product requirements NOT inferable**: Missing user decisions about desired behavior, feature scope, or priorities must be flagged as questions.

### 2.3 Task Status Assignment

Use these statuses:

| Status | Meaning |
|--------|---------|
| `NEW` | Not evaluated yet (default if omitted) |
| `NEEDS_REVIEW` | Previously evaluated, but a material change invalidated that evaluation. Not PR review. |
| `READY` | Clear, testable, independently actionable, sized for one PR |
| `NEEDS_CLARIFICATION` | Specific user decisions needed (list them under Questions and blockers) |
| `NEEDS_BREAKDOWN` | Too large or complex; propose child scopes and ask for approval |
| `BLOCKED` | Dependency, conflict, unavailable prerequisite, or ambiguous artifact prevents progress |

**Reassessment:** For `NEEDS_REVIEW`, read the review reason and compare the changed requirements with the prior findings. Repeat all seven checks, including effects on dependent tasks. If reassessment is incomplete, retain `NEEDS_REVIEW` and explain what remains. On completion, move superseded findings and the review reason to `#### Evaluation history`. Keep a single current `#### Evaluation` with the new evidence and all still-applicable user decisions.

Only refinement can assign or restore `READY`. After evaluating `NEW` or `NEEDS_REVIEW`, choose `READY`, `NEEDS_CLARIFICATION`, `NEEDS_BREAKDOWN` or `BLOCKED` based on current evidence, never the previous status. Cosmetic edits alone do not invalidate an evaluation.

**Dependency resolution**: Treat missing, cyclic, `NEW` or `NEEDS_REVIEW` dependencies as blockers for dependent tasks only. Verify required changes in fetched `master` (including squash merges); an open PR is not enough. No stacked PRs.

### 2.4 Evaluation Sections Format

Use this format for the current evaluation of each assessed task:

```markdown
#### Evaluation

**User decision**: [If needed] Brief summary of required user choice.

**Architecture analysis**: Relevant code/architecture findings with file paths and patterns.

**Implementation plan**: Step-by-step approach, tools to use, expected artifacts.

**Blocked reason**: [If BLOCKED] Specific blocker requiring resolution.
```

---

## 3. Commit Evaluation Results

If no tasks are `READY`, go directly to section 5.1 **before** committing or publishing. Otherwise include any outstanding `NEEDS_REVIEW` entries and their reasons in the checkpoint, PR and summary.

### 3.1 Checkpoint During Evaluation

Edit **only** the coordination worktree's `TODO.md`. Commit after:
- Completing evaluation of the backlog
- Any consequential change or recovery from failure

**Commit message format**:
```
backlog: evaluate tasks for session <session-id>

Tasks evaluated: <count>
READY: <count>
NEEDS_REVIEW: <count>
BLOCKED: <count>
NEEDS_CLARIFICATION: <count>
NEEDS_BREAKDOWN: <count>
```

### 3.2 Verify Commit Content

Before pushing, verify the coordination branch contains **only** `TODO.md` changes:

```bash
git -C "$coordination_worktree" diff --name-only HEAD~1
```

Stop if other files are included. This is a refinement-only skill—no implementation artifacts belong here.

---

## 4. Push and Create Backlog PR

### 4.1 Push Coordination Branch

Push the `backlog/<session-id>` branch:

```bash
git push origin "refs/heads/backlog/$sessionId:refs/heads/backlog/$sessionId"
```

Skip if remote HEAD already matches local verified SHA. Stop on unexpected divergence.

### 4.2 Look Up Existing PR

Before creating a PR, search for existing ones with the exact head:

```bash
gh api --paginate "repos/$slug/pulls" -f head="$owner:backlog/$sessionId" -f state=all
```

- **If found**: Reuse existing PR, update its description if needed
- **If not found**: Create new non-draft PR

### 4.3 Create PR (if needed)

**Title format**: `backlog: evaluation session <session-id>`

**Body format**:
```markdown
## Backlog Evaluation Summary

**Session ID**: <session-id>
**Base commit**: <baseCommit>
**Evaluation date**: <ISO timestamp>

### Task Status Breakdown

- **READY**: <count> tasks ready for implementation
- **NEEDS_REVIEW**: <count> pending reassessments (list IDs and reasons)
- **BLOCKED**: <count> tasks blocked (see details below)
- **NEEDS_CLARIFICATION**: <count> tasks awaiting decisions
- **NEEDS_BREAKDOWN**: <count> tasks need decomposition

### READY Tasks (eligible for backlog-process)

[List READY task IDs with titles]

### Action Items

- Review evaluation findings in TODO.md diff
- Approve READY tasks for implementation via `backlog-process` skill
- Respond to clarification questions for non-READY tasks
- Merge this PR before running backlog-process

### Next Steps

Once merged, run `/skill:backlog-process` to begin implementing READY tasks.
```

### 4.4 Verify PR Creation

After creating or reusing the PR:
1. Record PR URL and number
2. Verify PR is targeting `master` (or configured default branch)
3. Confirm TODO.md diff shows evaluation changes only

---

## 5. Handle Refinement-Only Scenarios

### 5.1 Zero READY Tasks

If evaluation finds **no tasks with status READY**, including when reassessments remain incomplete:

**Do NOT create a PR**. Instead:

1. **Present findings interactively**:
   ```
   📋 Backlog Refinement Complete
   
   No READY tasks found. All tasks require attention:
   
   • NEEDS_REVIEW (<count>): [list task IDs and remaining checks]
   • BLOCKED (<count>): [list task IDs and blockers]
   • NEEDS_CLARIFICATION (<count>): [list questions needed]
   • NEEDS_BREAKDOWN (<count>): [list proposed decompositions]
   
   Please resolve these items before proceeding:
   1. Answer clarification questions
   2. Approve breakdown proposals or adjust scope
   3. Unblock dependencies
   
   After resolving these items, re-run /skill:backlog-refinement to reassess readiness.
   ```

2. **Suggest next steps**: Recommend user edits to TODO.md or suggest running refinement again after changes.

3. **Do not commit or push**: Leave TODO.md uncommitted in the coordination worktree for user inspection if needed, but don't pollute Git history with non-actionable evaluations.

4. **Clean up worktree** (optional): Offer to remove the coordination worktree since no PR will be created.

### 5.2 Partial Readiness

If some tasks are READY but others need work:

1. **Proceed with PR creation**: Ready tasks justify a backlog PR
2. **Document non-READY items clearly**: User can address them in review or future sessions
3. **Note**: `backlog-process` will only pick up READY tasks from merged TODO.md

---

## 6. Finish Session

### 6.1 Final Verification

Before concluding:
1. Re-fetch `origin/master` and verify it hasn't moved significantly from FrozenBase
2. Confirm coordination branch is pushed and PR exists (if applicable)
3. Verify no uncommitted changes in original checkout

### 6.2 Summary Report

Output a session summary:

```
✅ Backlog Refinement Complete

Session ID: <session-id>
Base commit: <baseCommit>
Tasks evaluated: <count>

Status breakdown:
• READY: <count> → candidates for backlog-process after merge
• NEEDS_REVIEW: <count> (IDs and reasons)
• BLOCKED: <count>
• NEEDS_CLARIFICATION: <count>  
• NEEDS_BREAKDOWN: <count>

PR created: <URL> (or "No PR created - RefinementOnly scenario")

Next steps:
1. Review and merge backlog PR
2. Run /skill:backlog-process to implement READY tasks
3. Address non-READY tasks before next refinement session
```

### 6.3 Worktree Cleanup

**Do NOT remove coordination worktree yet**. Leave it for potential resume scenarios or user inspection. The user can manually clean up after merging the backlog PR, or a future session will handle cleanup.

---

## Key Constraints

- **No task implementation**: This skill evaluates and documents only
- **No task branches/worktrees**: Creating `agent/<TASK-ID>` worktrees is `backlog-process`'s responsibility
- **No worker invocations**: Running `run-worker.sh` or starting Pi workers is outside this skill's scope
- **TODO.md only**: Commits should contain only `TODO.md` changes
- **Never touch master directly**: All changes go through `backlog/<session-id>` branch and PR

---

## Related Skills

- **backlog-add**: Captures new tasks and flags material revisions for reassessment.
- **backlog-process**: Implements individually evaluated READY tasks merged to `master`.
