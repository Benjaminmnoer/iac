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

Read and follow **Coordination protocol** in `docs/backlog-workflow.md` before doing any work. Use phase `refinement`. Start from the clean original repository root (`repo`); never edit, stage, commit, switch, stash or reset there. Verify Git identity, `gh` authentication, `origin`, GitHub's default branch (`master`) and the tracked backlog. Use the verified `owner` and `slug` for every GitHub operation.

### 1.2 Check for Active Sessions

After fetching, inventory local and remote refs and registered worktrees. For each distinct session ID, query its exact same-repository head across all states:

```bash
git -C "$repo" for-each-ref --format='%(refname)' refs/heads/backlog/ refs/remotes/origin/backlog/
git -C "$repo" worktree list --porcelain
# Repeat for each sessionId from the coordination protocol.
gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:backlog/$sessionId" -f state=all
```

An open backlog PR is active even when clean. A branch without a PR or unpublished state is also active. Resume only a single verified refinement session, reusing its worktree, ID and recorded `Base commit`. Do not start a parallel session. Stop on unknown state, competing sessions, a different phase, divergence or a closed-unmerged PR. Never reuse a merged session.

### 1.3 Create New Session (if none active)

Freeze the fetched `origin/master` SHA as `baseCommit` and choose a new `sessionId` per the protocol. Evaluate `git -C "$repo" show "$baseCommit:TODO.md"` read-only first. On resume use the coordination copy and check it against fetched requirements. Do not create a branch just to report no actionable tasks.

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
4. **Verification plan**: Can each criterion be proved by code inspection or a static test? Identify the required tests and expected evidence. Never substitute a live operation or claim runtime success from a static check.
5. **Size**: Can one isolated worker implement and verify this in one coherent PR using the supplied references? If not, propose a breakdown. Judge scope by the work and evidence required, not a file count or speed target.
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

Only refinement can assign or restore `READY`. Update the task's `- Status:` field, not just its evaluation text. After evaluating `NEW` or `NEEDS_REVIEW`, choose `READY`, `NEEDS_CLARIFICATION`, `NEEDS_BREAKDOWN` or `BLOCKED` based on current evidence, never the previous status. Cosmetic edits alone do not invalidate an evaluation.

**Dependency resolution**: Treat missing, cyclic, `NEW` or `NEEDS_REVIEW` dependencies as blockers for dependent tasks only. Verify required changes in fetched `master` (including squash merges); an open PR is not enough. No stacked PRs.

### 2.4 Evaluation Sections Format

Write the current evaluation as a handoff to a fresh worker that cannot read the backlog. Resolve technical choices against the FrozenBase, check reference paths and name the relevant patterns rather than copying files. Record approved decisions separately from unanswered questions. Do not mark work `READY` if it requires a product decision, an unresolved architectural choice or verification beyond the permitted static checks.

For `READY`, fill in the following fields with task-specific evidence. Say `None` when no precedent or exclusion applies. For other tasks record only substantiated findings and the outstanding questions or blockers, not a speculative implementation.

```markdown
#### Evaluation

**User decision**: [If applicable] Agreed outcome and trade-offs to preserve.

**Architecture analysis**: Relevant paths, interfaces, dependency evidence and rationale.

**Implementation plan**: Ordered changes, including regression tests for changed behaviour.

**Reference implementation**: Existing path and the specific pattern to follow.

**Expected files**: Paths to add or change, including tests, and why.

**Constraints**: Compatibility, data protection, security and other invariants.

**Out of scope**: Explicit exclusions and adjacent work to leave alone.

**Verification plan**: Map each criterion to a static command or inspection, expected result and failure cases. Include the required AGENTS.md checks.

**Blocked reason**: [If BLOCKED] Specific blocker requiring resolution.
```

---

## 3. Commit Evaluation Results

Count only valid tasks with a current evaluation as `READY`. If none qualify, go directly to section 5.1 **before** committing or publishing. If the merged backlog already matches the evaluation and there is no session to resume, report that no PR is needed and stop. Otherwise include any outstanding `NEEDS_REVIEW` entries and their reasons in the checkpoint, PR and summary.

### 3.1 Checkpoint During Evaluation

Only for a new session with changes to publish, verify the unused sibling path and create the coordination worktree from the FrozenBase:

```bash
coordination_worktree="$repo.backlog-worktrees/backlog/$sessionId"
git -C "$repo" worktree add -b "backlog/$sessionId" "$coordination_worktree" "$baseCommit"
```

Edit only that worktree's `TODO.md`. Include the `## Backlog session` metadata with the first evaluation checkpoint. Review the staged diff and commit only verified changes. On resume skip completed steps, including an already published evaluation.

```bash
git -C "$coordination_worktree" add -- TODO.md
git -C "$coordination_worktree" diff --cached
git -C "$coordination_worktree" commit -m "$message" -- TODO.md
```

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
git -C "$coordination_worktree" diff --name-only "$baseCommit" HEAD
```

Stop if other files are included or if upstream edits invalidate the evaluation. Never create an empty PR.

---

## 4. Push and Create Backlog PR

### 4.1 Push Coordination Branch

Recheck the exact head, remote ref and PR before pushing as required by the coordination protocol. Skip an identical SHA; stop on unexpected divergence, closed or merged sessions, or lookup failure.

```bash
git -C "$coordination_worktree" push origin "refs/heads/backlog/$sessionId:refs/heads/backlog/$sessionId"
```

### 4.2 Look Up Existing PR

Before creating a PR, search for existing ones with the exact head:

```bash
gh api --paginate --method GET "repos/$slug/pulls" -f head="$owner:backlog/$sessionId" -f state=all
```

Reuse only a single **open** PR with verified repository, `master` base, exact head and published SHA. Never update or recreate a merged or closed PR. Stop on ambiguous, failed or partial reads. Only a successful lookup proving absence permits creation.

### 4.3 Create PR (if needed)

Use `title` = `backlog: evaluation session <session-id>` and the `body` below for a non-draft PR. Never request Codex review on a backlog PR.

```bash
gh pr create --repo "$slug" --base master --head "backlog/$sessionId" --title "$title" --body "$body"
```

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

Repeat the exact lookup after creation, even after an apparent failure. Verify the head SHA, target `master` and `TODO.md`-only PR diff. Report the URL and number. If publication cannot be confirmed, preserve the worktree and local checkpoints and report the incomplete step; never blindly retry.

---

## 5. Handle Refinement-Only Scenarios

### 5.1 Zero READY Tasks

If evaluation finds **no tasks with status READY**, including when reassessments remain incomplete:

**Do NOT create a PR**. Instead:

1. **Present findings interactively**:
   ```
   Backlog refinement complete. No READY tasks found.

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

3. **Do not commit or push**: Report the findings without creating a new coordination branch. Preserve any resumed worktree and checkpoints unchanged.

### 5.2 Partial Readiness

If some tasks are READY but others need work:

1. **Proceed with PR creation**: Ready tasks justify a backlog PR
2. **Document non-READY items clearly**: User can address them in review or future sessions
3. **Note**: `backlog-process` will only pick up READY tasks from merged TODO.md

---

## 6. Finish Session

### 6.1 Final Verification

Before concluding:
1. Re-fetch `origin/master` and report any upstream edits that invalidate the evaluation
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
- If published, review and merge the backlog PR before running /skill:backlog-process.
- Otherwise resolve outstanding questions and re-run /skill:backlog-refinement.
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
