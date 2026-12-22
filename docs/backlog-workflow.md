# Backlog Workflow Documentation

Start with `/skill:backlog-add` to discuss an idea. A clear, self-contained change can be implemented directly as a **OneShot** with your approval. Otherwise, use three separately invoked stages:

| Stage | Command | Result |
| --- | --- | --- |
| 1. Capture | `/skill:backlog-add [idea]` | Approved edits on your current branch, left uncommitted |
| 2. Refine | `/skill:backlog-refinement` | Evaluation of the merged backlog and a reviewable backlog PR when work is ready |
| 3. Process | `/skill:backlog-process` | Task PRs for eligible work on `origin/master` and a separate tracking PR |

Nothing automatically starts the next stage. Merge captured tasks before refining them, and merge their evaluations before processing them. Unrelated new work does not invalidate an existing evaluation.

## Infrastructure Overview ✅

### Components Status

| Component | Location | Status | Description |
|-----------|----------|--------|-------------|
| **Add Skill** | `.agents/skills/backlog-add/SKILL.md` | ✅ Present | Interactive task capture or direct implementation |
| **Refinement Skill** | `.agents/skills/backlog-refinement/SKILL.md` | ✅ Present | Task evaluation and analysis |
| **Process Skill** | `.agents/skills/backlog-process/SKILL.md` | ✅ Present | Task implementation coordination |
| **Worker Launcher** | `.agents/skills/backlog-process/run-worker.sh` | ✅ Present | Spawns isolated worker sessions |
| **Worker Template** | `.agents/skills/backlog-process/worker.md` | ✅ Present | Worker agent instructions |
| **Backlog File** | `TODO.md` | ✅ Present | Task tracking and evaluation |
| **Domain Model** | `GLOSSARY.md` | ✅ Present | Terminology definitions |

### Validation scripts

| Domain | Location | Purpose |
|-------|----------|---------|
| OpenTofu | `tests/validate-terraform.sh` | OpenTofu validate, tfsec, checkov |
| Ansible | `tests/validate-ansible.sh` | Ansible syntax, ansible-lint |
| Kubernetes | `tests/validate-kubernetes.sh` | YAML validation, SOPS verification |

---

## Workflow Architecture

### Hosted coordination and local implementation

Start the three skills with your hosted model selected in Pi. Capture (including approved OneShots), refinement, coordination and independent verification use that session's model. Only processing launches workers. Each implementation or correction runs in a fresh Pi session pinned to `ollama/qwen3.5:27b-q4_K_M`, one at a time.

**Before leaving processing unattended:**

1. On the serving machine, check `ollama ps` while the model is loaded. This workflow targets a context of 65,536 tokens. GPU residency alone does not tell Pi the window size.
2. In your personal `~/.pi/agent/models.json`, set `"contextWindow": 65536` on the existing `qwen3.5:27b-q4_K_M` entry under `providers.ollama.models`. Preserve other settings. Do not copy the configuration into Git or a prompt.
3. From the repository root, verify Pi's view without sending a prompt:

   ```bash
   bash .agents/skills/backlog-process/run-worker.sh --check-model
   ```

Pi rounds 65,536 to `65.5K`. A listing of `128K` overestimates this Ollama window. The check verifies the exact provider/model and displayed context, not server availability, GPU usage or inference quality. Processing runs it before the first delegation, not for PR reconciliation alone. A shared setup failure stops new launches without consuming attempts or failing untouched tasks.

### Roles

#### Add Skill (`backlog-add`)
- **Owns**: Understanding the problem, checking for overlap and proposing outcomes, acceptance criteria and known dependencies.
- **Writes**: Approved task changes in `TODO.md`, agreed terms in `GLOSSARY.md` and justified architectural decisions in `docs/adr/`.
- **Never**: Grants `READY`, commits changes, publishes branches or starts another backlog stage.

#### Refinement Skill (`backlog-refinement`)
- **Owns**: BacklogDocument analysis, evaluation findings, backlog PR creation
- **Creates**: `backlog/<session-id>` coordination branch with TODO.md changes only
- **Never**: Implements tasks, creates task worktrees, touches code files
- **Stops at**: Creates backlog PR for user review; interactive if no READY tasks

#### Process Skill (`backlog-process`)
- **Owns**: Task implementation coordination, worker delegation, task PR creation
- **Creates**: Its own `backlog/<session-id>` coordination branch and an `agent/<TASK-ID>` branch for each eligible task.
- **Requires**: Each selected task's own current evaluation and `READY` status merged to `master`, with dependencies satisfied and no conflicts
- **Stops at**: Verified task PRs with review requests and a separate processing backlog PR for tracking changes.

#### Worker Agent
- **Owns**: Task implementation and testing in isolated worktree
- **Never**: Reads or changes the backlog or archive, stages or commits changes, interacts with remotes or GitHub, decrypts secrets or performs live infrastructure operations
- **Spawned by**: Process skill via `run-worker.sh`

## Coordination protocol

Both `/skill:backlog-refinement` and `/skill:backlog-process` must follow this protocol. Run **one coordinator at a time**. Each phase has its own session ID, FrozenBase and backlog PR. A merged refinement branch is never the processing branch. `/skill:backlog-add` uses neither.

```text
$repo/                                    # Original checkout: leave branch, index and files untouched
$repo.backlog-worktrees/
├── backlog/<session-id>/                 # Coordination worktree for one phase
│   ├── TODO.md                           # All checkpoints
│   └── docs/TODO-archive.md              # Only processing may move verified merged tasks here
└── agent/<TASK-ID>/                      # Implementation only, from processing's FrozenBase
```

### Discover sessions before writing

1. Set `repo` to the canonical original checkout root. Check staged, unstaged and untracked files; stop if dirty. Derive `owner` and `slug` (`owner/repo`) from `origin`. Verify GitHub's default branch is `master`. Scope every `gh` call by API path or `--repo`. Stop on any failed or incomplete session lookup.
2. Fetch `master`, `backlog/*` and `agent/*` from `origin`. Compare remote-tracking refs to live heads; a cached ref alone is not proof of a remote branch. Include registered worktrees and same-repository backlog PRs even when a branch was deleted. Processing also needs task PRs whose branches no longer exist. Ignore unrelated forks and never adopt a PR with unknown ownership. Use `--method GET` explicitly for API reads (`-f` otherwise selects POST). Never use a wildcard in GitHub's `head` parameter.

   ```bash
   git -C "$repo" fetch origin 'refs/heads/master:refs/remotes/origin/master' 'refs/heads/backlog/*:refs/remotes/origin/backlog/*' 'refs/heads/agent/*:refs/remotes/origin/agent/*'
   git -C "$repo" ls-remote --heads origin master 'backlog/*' 'agent/*'
   gh api --paginate --method GET "repos/$slug/pulls" -f state=all --jq '.[] | select(.head.ref | startswith("backlog/") or startswith("agent/")) | [.head.repo.full_name, .head.ref, .number]'
   ```

3. Use the skill's exact-head lookup for each distinct candidate. Verify head repository, branch, SHA and base before adopting a PR. An open PR is active even with a clean worktree. A branch without a PR, a dirty coordination worktree or unpublished commits also require recovery. A merged session is historical only when all remaining heads are accounted for by its final PR head and the worktree is clean, including after a squash merge. Do not rely on ancestry from `master` alone.
4. Stop and ask about multiple candidates, unresolved closed-unmerged PRs, unexpected changes beyond a merged head, conflicting refs or unclear ownership. Resume only the matching phase; if another phase owns the active session, report it and stop. Never start a competing session.

### Establish or recover the FrozenBase

- **New:** Choose an unused `sessionId` (UTC date, then a numeric suffix on collisions). Check historical heads and PRs too. Set `baseCommit` to the full SHA from `git -C "$repo" rev-parse --verify origin/master`. Confirm `TODO.md` is tracked there. Check canonical sibling paths and registered worktrees before creating anything. Make no metadata-only commits.
- **First checkpoint:** In the coordination copy of `TODO.md`, replace any prior session metadata with one `## Backlog session` section above the task outline. Record `Session ID`, `Phase` (`refinement` or `processing`), `Target` (`master`), `Base commit` (full SHA) and `Started` (UTC). Commit this with the first substantive change. A section inherited from a previous merge does not identify a live session.
- **Resume:** Match the session ID and phase to its branch and coordination checkpoint. Verify the base against the first session commit's parent. Reuse the registered worktree, or attach its existing branch at a verified unused path without `-b`. For a verified remote-only branch, track its exact ref. Fast-forward only a clean, strictly behind worktree. Recover a pre-checkpoint base only if the untouched branch start can be established. If uncertain, preserve edits and ask; never reset, rebase or stash to force a match.
- **Publish:** Before any push, verify the coordination worktree is on `backlog/$sessionId`, is clean and contains only allowed changes across the **entire** session. Re-fetch the target and check for conflicting backlog edits. Recheck the live branch SHA and its exact PR in all states. Push only an absent new ref or an expected fast-forward, without force. Skip identical heads. Never push to a merged or closed session or treat API errors as absence. Check the original checkout is unchanged at the end.

## Session Lifecycle

```mermaid
graph TD
    subgraph "1. Capture"
        Add[Start /skill:backlog-add] --> Check[Check existing and archived tasks]
        Check --> Choice{OneShot and approved for direct work?}
        Choice -->|Yes| Direct[Implement and test locally without a task]
        Choice -->|Backlog| Discuss[Interview with grill-with-docs]
        Discuss --> Confirm[Confirm complete task proposal]
        Confirm -->|Approved| Edit[Edit TODO.md locally]
    end
    Edit --> Merge[User submits and merges changes]
    Merge --> A

    subgraph "2. Refine"
        A[Start /skill:backlog-refinement] --> B[Fetch origin/master]
        B --> C[Discover or resume refinement session]
        C --> D[Evaluate the fetched backlog]
        D --> F{READY tasks exist?}
        F -->|Yes| G[Checkpoint changes in refinement worktree]
        F -->|No| H[Ask user and stop without a PR]
        G --> I[Push backlog branch]
        I --> J[Create backlog PR]
    end

    J --> K[User reviews and merges]

    subgraph "3. Process"
        K --> L[Start /skill:backlog-process]
        L --> M[Read fetched backlog and reconcile existing PRs]
        M --> N[Check evaluation and dependencies per task]
        N --> Handoff[Prepare approved handoff and check worker prerequisites]
        Handoff --> O[Checkpoint each eligible task in the processing worktree]
        O --> P[Create task worktree]
        P --> Q[Run worker via run-worker.sh]
        Q --> R[Verify worker output]
        R --> S{Passes?}
        S -->|Yes| T[Commit + Push branch]
        S -->|Actionable correction, up to twice| Retry[Recheck compatibility and checkpoint attempt]
        Retry --> Q
        S -->|Unresolved| U[Checkpoint FAILED and preserve work]
        T --> V[Create or reuse verified open task PR]
        V --> W[Verify review request]
        W --> X[Record progress and continue independent work]
        U --> X
        X --> Y[Publish processing backlog PR at session end]
    end
```

---

## Usage Guide

### Stage 1: Capture an idea or implement a OneShot

```text
/skill:backlog-add
/skill:backlog-add I want to improve local testing for infrastructure changes
```

Without an argument the skill asks what you want to accomplish. It checks the code, `TODO.md` and `docs/TODO-archive.md` (if present) before interviewing. For example, the testing idea overlaps `DEV-002`. You can revise that task, propose related work with a dependency, keep genuinely distinct work separate, or stop.

**OneShot:** If the outcome, implementation and checks are clear, no dependency or design decision remains open and the work fits one session, the skill offers direct implementation. It summarizes the scope, acceptance criteria and tests, then waits for your choice: implement directly, use the backlog, or stop. Only explicit approval starts implementation. A OneShot uses the current branch, leaves changes uncommitted and creates no task, ID or worker. Normal checks and PR rules still apply. If the scope grows, the agent pauses, preserves the work and offers an interview. An interview can also reveal a OneShot.

**Backlog:** The skill invokes the global `grill-with-docs` interview, which uses `grilling` and `domain-modeling`. These are user-installed skills under `~/.agents/skills/`, not copies in the repository. If a required skill is missing, the interview stops and identifies it. The interview records agreed terminology and offers an ADR only for a consequential, non-obvious trade-off that is hard to reverse.

Review all proposed edits together, including any split into independent tasks, new categories, IDs and dependencies. The skill allocates the next unused number per prefix across the backlog, archive and proposal. It never reuses IDs. Only after your approval does it change `TODO.md`:

- New entries start at `NEW`. Only refinement can grant `READY`.
- Material changes to an evaluated, unstarted task set `NEEDS_REVIEW` and record a review reason. Prior decisions and findings are preserved. Spelling and formatting fixes do not invalidate readiness.
- Work in progress, failed work, tasks in PR review and terminal tasks are not reset. Archived entries are read-only.

Review the local diff and submit it through your normal PR workflow. Refinement reads `origin/master`, not your uncommitted changes.

### Stage 2: Evaluate Your Backlog

**Prerequisites**:
- Clean working directory: `git status` should show "nothing to commit"
- TODO.md exists with tasks under `## Tasks` section

**Steps**:

1. **Invoke refinement skill**:
   ```bash
   /skill:backlog-refinement
   ```

2. **What happens automatically**:
   - Fetches latest `origin/master`
   - Checks for active sessions and resumes only a verified refinement session
   - Evaluates all tasks in the fetched `TODO.md` and prepares a self-contained implementation and verification plan for each `READY` task
   - Reassesses `NEEDS_REVIEW` tasks against current requirements and preserves earlier findings as history
   - Assigns `READY`, `BLOCKED`, `NEEDS_CLARIFICATION` or `NEEDS_BREAKDOWN` after evaluation; incomplete reassessments remain `NEEDS_REVIEW`
   - If there are `READY` tasks and changes to publish, creates or reuses the refinement worktree, commits `TODO.md` there and opens or reuses a backlog PR

3. **If no READY tasks found**: Skill enters interactive mode and asks you to:
   - Answer clarification questions
   - Unblock dependencies
   - Approve task breakdown proposals
   - Edit TODO.md with missing information

4. **Review the backlog PR**: Check evaluation findings, approve or request changes

5. **Merge the backlog PR**: Only tasks with a current evaluation and `READY` status become candidates for processing.

### Stage 3: Implement READY Tasks

**Prerequisites**:
- Clean working directory
- For new work, at least one `READY` task with its own current `#### Evaluation` in `origin/master:TODO.md`. Existing work can be reconciled even when nothing new is ready.
- Before delegation, check the [local model setup](#hosted-coordination-and-local-implementation) and install the validation tools listed in [the processing skill](../.agents/skills/backlog-process/SKILL.md#25-check-worker-prerequisites-before-claiming-work).

**Steps**:

1. **Invoke process skill**:
   ```bash
   /skill:backlog-process
   ```

2. **What happens automatically**:
   - Reads the fetched backlog, not local or unmerged task edits
   - Skips `NEW`, `NEEDS_REVIEW` and other ineligible entries without changing them
   - Verifies each candidate's own evaluation, merged dependencies and compatibility with other work
   - Runs eligible tasks sequentially in file order, checkpointing progress in a separate processing worktree:
     - Creates `agent/<TASK-ID>` worktree from frozen base
     - Delegates only the approved task and its current findings to an isolated local worker
     - Independently reviews the diff and new files, checks every criterion and reruns the full static verification plan, including checks for skips and soft failures
     - Commits changes and pushes branch
     - Creates task PR with validation results
     - Verifies or requests `@codex review` once per open task PR
   - Publishes a separate processing backlog PR with status updates and any verified archive moves. Backlog PRs do not get Codex requests.

3. **Review task PRs**: Check each PR's implementation and validation results

4. **Review and merge separately**: Merge approved task PRs and the processing backlog PR through normal review. Re-run processing to reconcile merged or closed tasks. Only verified merges move to `docs/TODO-archive.md`.

#### What happens while you are away

Processing defers task-specific questions to the final report. It does not relax verification to keep the queue moving.

- **Correctable defect:** The coordinator supplies a failing example, expected result and focused correction to a fresh local worker in the same worktree. The limit is one initial attempt and two corrections across restarts, not a retry quota.
- **Architecture or context problem:** The coordinator checks the approved design and remaining work. It may clarify an existing decision or narrow the reference set, never the acceptance criteria. If no safe correction is available, it records the conflict or proposed split.
- **Unresolved task:** A missing user decision, unavailable prerequisite or repeated failure ends the attempt without waiting. The coordinator preserves the edits, checkpoints `FAILED` with evidence and the next action, skips dependants and continues independent work. The failed implementation gets no commit or PR. After repeated local failures, the report can offer a separate hosted handoff. That requires explicit approval for that task after the run; it is never an automatic fourth attempt.
- **Unsafe session:** Unclear ownership, a possibly running worker or a failed checkpoint stops further delegation. Incomplete publication of a verified commit remains `PUBLISH_PENDING`, not `FAILED`.

Review the processing backlog PR and summary for preserved worktree paths, outstanding checks, questions and approval requests. Manual review and merging still apply.

#### Example: Mixed backlog on master

| Task | Status | Evidence or dependency | Processing decision |
| --- | --- | --- | --- |
| `EX-001` | `NEW` | Not evaluated | Skip |
| `EX-002` | `NEEDS_REVIEW` | Previous evaluation exists | Skip |
| `EX-003` | `READY` | Current evaluation, depends on `EX-002` | Skip until the dependency is satisfied |
| `EX-004` | `READY` | Current evaluation, independent and compatible | Process |
| `EX-005` | `READY` | No evaluation of its own | Skip and request refinement |

Only `EX-004` qualifies. Without it, processing reports the reasons and starts no new work.

### Task Definition Format

Tasks must follow this format in `TODO.md`:

```markdown
### TASK-ID — Concise Title

- Status: NEW  # Default status for new tasks
- Depends on: None  # or comma-separated TASK-IDs

#### Description

Clear description of desired functionality. Include context and constraints.

#### Acceptance criteria

- Testable criterion 1
- Testable criterion 2
```

**After refinement**, update the task's `- Status:` field and add the current findings. For `READY` tasks these double as a handoff to a worker that cannot read the backlog. Older current evaluations with equivalent evidence remain usable; missing headings alone do not revoke readiness. Never fill gaps from another task or evaluation history.

```markdown
#### Evaluation

**User decision**: [If applicable] Approved decisions to preserve.

**Architecture analysis**: Paths, interfaces, dependency evidence and rationale.

**Implementation plan**: Ordered changes and regression tests.

**Reference implementation**: Existing path and pattern to follow, or None.

**Expected files**: Paths and purpose of each change, including tests.

**Constraints**: Security, compatibility and other invariants.

**Out of scope**: Exclusions, or None.

**Verification plan**: Each criterion → static command or inspection → expected result, including failure cases. Include AGENTS.md checks.

**Blocked reason**: [If BLOCKED] Specific blocker requiring resolution.
```

**During processing**, keep `- Status:` current and add checkpoint details:

```markdown
#### Implementation

**Session**: <session ID and starting SHA>
**Attempt**: <1 to 3, worker exit status>
**Verification**: complete / incomplete / blocked
**Reason**: <verified cause or none>
**Next action**: <correction, decision, prerequisite or none>

**Changes**:
- `<file>`: what changed and why

**Acceptance Criteria Results**:
- ✅ Criterion 1: evidence
- ✅ Criterion 2: evidence

**Validation**: commands and results

**Implementation SHA**: <verified commit, if available>
**PR**: #<number> <URL> (if published)
**Codex review request**: pending / unconfirmed / confirmed <comment URL, if verified>
```

### Example: Full Workflow

**Step 1**: Run `/skill:backlog-add Add monitoring for the new VM`, approve the proposed task and merge the captured entry through a PR:
```markdown
### DEV-005 — Add monitoring for new VM

- Status: NEW
- Depends on: INFRA-002a

#### Description
Declare Node Exporter for the new Proxmox VM and configure Prometheus scraping and a Grafana dashboard in Git.

#### Acceptance criteria
- The Node Exporter playbook targets the new VM
- The Prometheus configuration includes the VM's metrics endpoint
- The dashboard queries use the configured target labels
```

**Step 2**: User runs `/skill:backlog-refinement`

**Step 3**: Suppose the required Prometheus changes are not merged yet. Refinement sets `- Status: BLOCKED` and records:
```markdown
#### Evaluation

**Dependency check**: Requires INFRA-002a (Prometheus deployment) to be merged first.

**Architecture analysis**:
- Check `infrastructure/controllers/prometheus/` for existing setup
- Node Exporter typically deployed via Prometheus Operator
- Review existing scrape configs in `infrastructure/config/prometheus/`

**Blocked reason**: INFRA-002a must be completed first.
```

**Step 4**: If other tasks are ready, review and merge the backlog PR. Otherwise refinement reports the blocker without a PR. Complete INFRA-002a through a separate PR.

**Step 5**: User runs `/skill:backlog-refinement` again

**Step 6**: After verifying the merged dependency, refinement sets `- Status: READY` and records:
```markdown
#### Evaluation

**Dependency check**: ✅ INFRA-002a merged to master (verified)

**Architecture analysis**: Prometheus Operator is declared in Git. Configure the target separately from the controller release.

**Implementation plan**: Declare the exporter, register the target and add dashboard queries using the same instance label. Test for mismatched labels.

**Reference implementation**: Follow the resource list pattern in `infrastructure/config/cert-manager/kustomization.yaml`.

**Expected files**: Exporter playbook under `ansible/playbooks/`, target under `infrastructure/config/prometheus/`, dashboard under `infrastructure/config/grafana/` and a target/label regression test under `tests/`.

**Constraints**: Preserve existing targets and controller versions.

**Out of scope**: Live deployment and dashboard provisioning outside Git.

**Verification plan**: Run AGENTS.md checks. Inspect the playbook's host selector for the new VM. Check the target matches the declared endpoint and dashboard queries select that instance; the regression test must reject a mismatched label.
```

**Step 7**: User merges new backlog PR with DEV-005 as READY

**Step 8**: User runs `/skill:backlog-process`

**Step 9**: Processing publishes the verified implementation in a task PR and updates tracking in a separate backlog PR.

---

## Task Status Transitions

### Capture and refinement states

`backlog-add` can flag a material revision for reassessment, but only `backlog-refinement` can assign or restore `READY`. `NEEDS_REVIEW` refers to requirements; `IN_REVIEW` refers to a published implementation.

| Status | Meaning | Transition To |
|--------|---------|---------------|
| `NEW` | Not evaluated yet | READY, NEEDS_CLARIFICATION, NEEDS_BREAKDOWN, BLOCKED |
| `NEEDS_REVIEW` | Evaluation outdated after a material change | READY, NEEDS_CLARIFICATION, NEEDS_BREAKDOWN, BLOCKED after reassessment |
| `READY` | Clear, testable, independently actionable | IN_PROGRESS or NEEDS_REVIEW if materially revised |
| `NEEDS_CLARIFICATION` | User decisions required | Reassess after answers; NEEDS_REVIEW for material changes |
| `NEEDS_BREAKDOWN` | Too large/complex | Reassess after approved split; new child tasks start at NEW |
| `BLOCKED` | Dependency/conflict prevents progress | Reassess after resolution; NEEDS_REVIEW for material changes |

### Processing Phase States

| Status | Meaning | Transition To |
|--------|---------|---------------|
| `READY` | From refinement phase | IN_PROGRESS |
| `IN_PROGRESS` | Worker session started | PUBLISH_PENDING or FAILED |
| `PUBLISH_PENDING` | Verified implementation; push, PR or review request not yet confirmed | IN_REVIEW, DONE or CLOSED after reconciliation |
| `IN_REVIEW` | Open PR with confirmed review request | DONE or CLOSED |
| `DONE` | Task PR merged | Archived in docs/TODO-archive.md |
| `FAILED` | Implementation or verification could not finish | Preserve work; retry only with explicit user approval |
| `CLOSED` | PR closed without merge | Terminal state |

---

## Domain Model (see GLOSSARY.md)

Key terms defined in `GLOSSARY.md`:

- **OneShot**: Approved direct work outside the backlog, not a task status
- **BacklogDocument**: `TODO.md`, which can contain tasks at different stages
- **BacklogTask**: A tracked unit of planned work with a permanent ID
- **ReadyTask**: A task with a current evaluation and `READY` status merged to `master`
- **FrozenBase**: Git SHA of origin/master when session starts; task branches derive from this
- **BacklogSession**: One independently resumable run of either refinement or processing
- **CoordinationWorktree**: Isolated backlog checkpoints and, during processing, verified archive moves
- **TaskWorktree**: Worktree for implementing tasks (agent/<TASK-ID>)
- **CompatibilityCheck**: Confirm the task still matches fetched requirements and dependencies before delegation and publication

---

## Validation Requirements

Follow the static checks in `AGENTS.md` from the root of the worktree being verified. Never deploy, operate on a live cluster or decrypt secrets to satisfy a task. Report missing tools and skipped checks even if a script exits successfully. A verified task requires evidence for each acceptance criterion and all required checks.

For workflow changes, run both offline regressions from the repository root:

```bash
./tests/backlog-skills.test.sh
./tests/run-worker.test.sh
```

The first checks coordinator command examples without executing them and compares the handoff fields and blocker reasons across prompts. The second checks the model preflight, worker isolation and report forwarding using temporary Git worktrees and a mock Pi executable. Neither contacts GitHub or a model.

---

## Error Handling

### Common Issues

| Issue | Symptom | Resolution |
|-------|---------|------------|
| **Dirty working tree** | Refinement or processing won't start | Review and finish local changes first |
| **Missing or stale evaluation** | Processing skips the affected task | Run `/skill:backlog-refinement` and merge its findings |
| **No READY tasks** | Refinement enters interactive mode | Answer questions, update TODO.md |
| **Unresolved worker failure** | `FAILED` after at most one initial attempt and two corrections | Preserve work, never publish the failed implementation; continue unrelated tasks |
| **GitHub write uncertain** | Verified task remains `PUBLISH_PENDING` | Reconcile the exact remote state before retrying; do not repeat the worker |
| **Base commit drift** | Session base differs from master | Check compatibility per task; pause affected work and preserve edits |

### Recovery Procedures

Re-run the same skill from the original checkout. Follow the [coordination protocol](#coordination-protocol). Recover the ID, phase and FrozenBase from `## Backlog session` in the coordination branch's `TODO.md`, not today's `master`. Local-only checkpoints and uncommitted worker edits require the same clone.

For processing, compare each checkpoint to the task branch, worktree and exact PR. A merged PR becomes `DONE` and is archived once; closed without merge becomes `CLOSED`. An open PR stays `PUBLISH_PENDING` until the exact `@codex review` comment is confirmed. Record `unconfirmed` before sending, `pending` only for definite rejection, and `confirmed` with the verified URL on success. If a write is uncertain or a verified comment disappears, re-read all pages and ask before reposting.

---

## Best Practices

### For Users

1. **Write clear task descriptions**: Include context, constraints, and specific requirements
2. **Define testable acceptance criteria**: Use bullet points, avoid ambiguity
3. **One concern per task**: Makes PRs easier to review and revert
4. **Review backlog PR carefully**: Merged evaluation becomes source of truth
5. **Invoke each stage explicitly**: Capture, refine, then process. Existing eligible tasks don't need another interview.

### For Refinement Skill

1. **Evaluate exhaustively**: Check all tasks even if some are clearly blocked
2. **Document blockers clearly**: Specify what needs to change for READY status
3. **Don't skip interactive mode**: If no READY tasks, engage user for decisions
4. **TODO.md only**: Commit only evaluation changes, no code artifacts

### For Process Skill

1. **Verify each task separately**: Don't process missing, outdated or unmerged evaluations
2. **Check dependencies rigorously**: Verify in merged master, not open PRs
3. **Sequential processing**: Complete one task fully before starting next
4. **Independent verification**: Don't trust worker reports blindly

### For Workers

1. **Stay scoped**: Implement ONLY the assigned task
2. **Follow AGENTS.md patterns**: Use existing architectural conventions
3. **Manage context**: Read references and related code selectively. Summarize successes; preserve failure evidence, skipped checks and blockers. Redact sensitive output. Never trade away tests or criteria to save context.
4. **Don't commit**: Leave staging/committing to coordinator

---

## Troubleshooting

### Skill not found

Run `/reload` in Pi after adding or editing a skill. All three project commands live under `.agents/skills/` and require explicit invocation. If the interview fails, check the global skills listed in stage 1.

### A READY task was skipped

Check the task's own `#### Evaluation`, status, dependencies and conflicting work on `origin/master`. Historical findings are not a current evaluation. Refine the affected task and merge the result. Unrelated eligible work can proceed.

### "No READY tasks found - entering interactive mode"

No task currently qualifies. Resolve any pending reassessments, blockers, questions or proposed splits, then re-run refinement.

### Worker validation fails repeatedly

Check:
- Are validation tools installed? (`tofu`, `tfsec`, `checkov`, `ansible-lint`)
- Does verification require live access? Report it as a limitation rather than requesting credentials.
- Does the task have unclear acceptance criteria? (revisit refinement)

---

## References

- **Add Skill**: `.agents/skills/backlog-add/SKILL.md`
- **Refinement Skill**: `.agents/skills/backlog-refinement/SKILL.md`
- **Process Skill**: `.agents/skills/backlog-process/SKILL.md`
- **Worker Launcher**: `.agents/skills/backlog-process/run-worker.sh`
- **Domain Model**: `GLOSSARY.md`
- **Agent Guidelines**: `AGENTS.md`
- **Repository README**: `README.md`

---

## Changelog

### 2026-12-21: Split into Two Skills
- Separated combined `backlog` skill into `backlog-refinement` and `backlog-process`
- Created domain model in `GLOSSARY.md`
- Updated documentation to reflect two-phase workflow
- Old `backlog/` skill deprecated and removed

### 2026-12-19: Initial Implementation (DEV-001)
- Created combined backlog coordinator skill
- Implemented worker launcher with validation
- Documented workflow in this file
- Verified all infrastructure components present
