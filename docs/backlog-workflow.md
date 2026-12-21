# Backlog Workflow Documentation

Start with `/skill:backlog-add` to discuss an idea. A clear, self-contained change can be implemented directly as a **OneShot** with your approval. Otherwise, use three separately invoked stages:

| Stage | Command | Result |
| --- | --- | --- |
| 1. Capture | `/skill:backlog-add [idea]` | Approved edits on your current branch, left uncommitted |
| 2. Refine | `/skill:backlog-refinement` | Evaluation of the merged backlog and a reviewable backlog PR when work is ready |
| 3. Process | `/skill:backlog-process` | Implementation PRs for eligible tasks on `origin/master` |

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
- **Creates**: `agent/<TASK-ID>` branches for each eligible READY task
- **Requires**: Each selected task's own current evaluation and `READY` status merged to `master`, with dependencies satisfied and no conflicts
- **Stops at**: Task PRs created with @codex review comments

#### Worker Agent
- **Owns**: Task implementation and testing in isolated worktree
- **Never**: Reads/modifies `TODO.md`, stages/commits changes, interacts with Git remotes or GitHub
- **Spawned by**: Process skill via `run-worker.sh`

### Worktree Structure

```
$repo/                                    # Original checkout (master)
$repo.backlog-worktrees/                  # Isolated worktrees directory
├── backlog/<session-id>/                 # Refinement coordination worktree
│   └── TODO.md                           # Only file modified here
└── agent/<TASK-ID>/                      # Task implementation worktrees
    └── [task files]                      # Actual code changes
```

### Session Lifecycle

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
        B --> C[Create coordination worktree]
        C --> D[Read TODO.md + AGENTS.md]
        D --> E[Evaluate ALL tasks]
        E --> F{READY tasks exist?}
        F -->|Yes| G[Commit TODO.md evaluation]
        F -->|No| H[Interactive mode: ask user]
        G --> I[Push backlog branch]
        I --> J[Create backlog PR]
    end
    
    J --> K[User reviews & merges]
    
    subgraph "3. Process"
        K --> L[Start /skill:backlog-process]
        L --> M[Read TODO.md from fetched master]
        M --> N[Check evaluation and dependencies per task]
        N --> O[For each eligible READY task]
        O --> P[Create task worktree]
        P --> Q[Run worker via run-worker.sh]
        Q --> R[Verify worker output]
        R --> S{Passes?}
        S -->|Yes| T[Commit + Push branch]
        S -->|No| U[Correction pass or FAIL]
        T --> V[Create/update PR]
        V --> W[Add @codex review comment]
        W --> X[Next task or finish]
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
   - Checks for existing sessions (resumes if found)
   - Creates new `backlog/<timestamp>` branch
   - Evaluates all tasks in `TODO.md`
   - Reassesses `NEEDS_REVIEW` tasks against current requirements and preserves earlier findings as history
   - Assigns `READY`, `BLOCKED`, `NEEDS_CLARIFICATION` or `NEEDS_BREAKDOWN` after evaluation; incomplete reassessments remain `NEEDS_REVIEW`
   - If any tasks are `READY`, commits `TODO.md` changes and creates a backlog PR for review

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
- For new work, at least one `READY` task with its own current `#### Evaluation` in `origin/master:TODO.md`

**Steps**:

1. **Invoke process skill**:
   ```bash
   /skill:backlog-process
   ```

2. **What happens automatically**:
   - Reads the fetched backlog, not local or unmerged task edits
   - Skips `NEW`, `NEEDS_REVIEW` and other ineligible entries without changing them
   - Verifies each candidate's own evaluation, merged dependencies and compatibility with other work
   - Processes eligible tasks sequentially in file order:
     - Creates `agent/<TASK-ID>` worktree from frozen base
     - Delegates to isolated worker session
     - Verifies implementation against acceptance criteria
     - Commits changes and pushes branch
     - Creates task PR with validation results
     - Adds `@codex review` comment

3. **Review task PRs**: Check each PR's implementation and validation results

4. **Merge task PRs**: Once approved, merge to master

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

**After Refinement**, skill adds:

```markdown
#### Evaluation

**User decision**: [If needed] Brief summary of required user choice.

**Architecture analysis**: Relevant code/architecture findings with file paths.

**Implementation plan**: Step-by-step approach, tools to use.

**Blocked reason**: [If BLOCKED] Specific blocker requiring resolution.
```

**After Processing**, skill adds:

```markdown
#### Implementation

**Status**: IN_PROGRESS / PUBLISH_PENDING / IN_REVIEW / DONE / FAILED

**Changes**: 
- `<file>`: what changed and why

**Acceptance Criteria Results**:
- ✅ Criterion 1: evidence
- ✅ Criterion 2: evidence

**Validation**: commands and results

**PR**: #<number> <URL> (if published)
```

### Example: Full Workflow

**Step 1**: Run `/skill:backlog-add Add monitoring for the new VM`, approve the proposed task and merge the captured entry through a PR:
```markdown
### DEV-005 — Add monitoring for new VM

- Status: NEW
- Depends on: INFRA-002a

#### Description
Deploy Node Exporter for the new Proxmox VM and configure Prometheus scraping.

#### Acceptance criteria
- Node Exporter running as static pod or daemonset
- Prometheus discovering and scraping metrics
- Grafana dashboard available
```

**Step 2**: User runs `/skill:backlog-refinement`

**Step 3**: Refinement skill evaluates and finds dependency on INFRA-002a (Prometheus):
```markdown
#### Evaluation

**Dependency check**: Requires INFRA-002a (Prometheus deployment) to be merged first.

**Architecture analysis**: 
- Check `infrastructure/controllers/prometheus/` for existing setup
- Node Exporter typically deployed via Prometheus Operator
- Review existing scrape configs in `infrastructure/config/prometheus/`

**Status**: BLOCKED → INFRA-002a must be completed first
```

**Step 4**: User merges backlog PR, then completes INFRA-002a task

**Step 5**: User runs `/skill:backlog-refinement` again

**Step 6**: This time, dependency is satisfied:
```markdown
#### Evaluation

**Dependency check**: ✅ INFRA-002a merged to master (verified)

**Architecture analysis**: 
- Prometheus Operator available in cluster
- Scrape config pattern: `infrastructure/config/prometheus/scrapes.yaml`

**Implementation plan**:
1. Create Node Exporter deployment manifest
2. Add Prometheus scrape target configuration
3. Create or import Grafana dashboard JSON

**Status**: READY
```

**Step 7**: User merges new backlog PR with DEV-005 as READY

**Step 8**: User runs `/skill:backlog-process`

**Step 9**: Process skill creates task PR with implementation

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
| `PUBLISH_PENDING` | Implementation verified, awaiting PR | IN_REVIEW |
| `IN_REVIEW` | PR created with review request | DONE or CLOSED |
| `DONE` | Task PR merged | Archived in docs/TODO-archive.md |
| `FAILED` | Max correction attempts exceeded | Ready for manual retry |
| `CLOSED` | PR closed without merge | Terminal state |

---

## Domain Model (see GLOSSARY.md)

Key terms defined in `GLOSSARY.md`:

- **OneShot**: Approved direct work outside the backlog, not a task status
- **BacklogDocument**: `TODO.md`, which can contain tasks at different stages
- **BacklogTask**: A tracked unit of planned work with a permanent ID
- **ReadyTask**: A task with a current evaluation and `READY` status merged to `master`
- **FrozenBase**: Git SHA of origin/master when session starts; task branches derive from this
- **BacklogSession**: A refinement+processing pair with unique session ID
- **CoordinationWorktree**: Worktree for managing TODO.md (backlog/<session-id>)
- **TaskWorktree**: Worktree for implementing tasks (agent/<TASK-ID>)
- **CompatibilityCheck**: Pre-delegation verification that upstream hasn't changed significantly

---

## Validation Requirements

Per `AGENTS.md`, all changes require validation:

### OpenTofu Changes (`terraform/`)
```bash
tofu init && tofu validate           # Syntax check
tfsec scan .                        # Security scan  
checkov -d terraform/               # Compliance check
```

**Automation**: Run `./tests/validate-terraform.sh` from the repository root.

### Ansible Changes (`ansible/`)
```bash
ansible-playbook --syntax-check playbook.yaml  # Syntax
ansible-lint playbook.yaml                     # Linting
```

**Automation**: Run `./tests/validate-ansible.sh` from the repository root.

### Kubernetes Manifests (`apps/`, `infrastructure/`, `cluster/`)
Run `./tests/validate-kubernetes.sh <directory>` for each directory from the repository root.
```bash
kubectl apply --dry-run=client -f manifest.yaml  # K8s validation
# SOPS verification: check for ENC[AES256_GCM markers in secrets
```

---

## Error Handling

### Common Issues

| Issue | Symptom | Resolution |
|-------|---------|------------|
| **Dirty working tree** | Refinement or processing won't start | Review and finish local changes first |
| **Missing or stale evaluation** | Processing skips the affected task | Run `/skill:backlog-refinement` and merge its findings |
| **No READY tasks** | Refinement enters interactive mode | Answer questions, update TODO.md |
| **Worker fails validation** | Status: FAILED after 2 attempts | Preserve worktree, manual intervention needed |
| **GitHub API error** | Can't create/comment on PR | Check `gh auth status` |
| **Base commit drift** | Session base differs from master | Check compatibility per task; pause affected work and preserve edits |

### Recovery Procedures

1. **Interrupted refinement session**:
   ```bash
   git worktree list --porcelain  # Find active backlog/<session-id> worktrees
   # Re-run /skill:backlog-refinement - will auto-detect and resume
   ```

2. **Interrupted processing session**:
   ```bash
   git worktree list --porcelain  # Find agent/<TASK-ID> worktrees
   git branch -a | grep "agent/"  # Check for existing task branches
   # Re-run /skill:backlog-process - will resume from checkpoint
   ```

3. **Lost coordination state**:
   - Base commit recoverable from TODO.md evaluation section
   - PR history available on GitHub
   - Local worktrees contain actual changes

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
3. **Report accurately**: Include all validation commands and outputs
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
- Are credentials available for required services?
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
