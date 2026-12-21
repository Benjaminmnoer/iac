# Backlog Workflow Documentation

This document describes the automated backlog management workflow for the IaC repository. The workflow is split into **two separate skills** that operate in sequence: evaluation and implementation.

```
User → TODO.md → backlog-refinement (evaluates) → User approves → backlog-process (implements) → PRs → GitHub Review
```

## Infrastructure Overview ✅

### Components Status

| Component | Location | Status | Description |
|-----------|----------|--------|-------------|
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

### Two-Phase Process

The backlog workflow operates in **two distinct phases**:

#### Phase 1: Refinement (`backlog-refinement`)
- **Purpose**: Analyze TODO.md, add evaluation findings, create backlog PR
- **Output**: Evaluated BacklogDocument with READY/BLOCKED status assignments
- **Does NOT**: Create task branches, implement tasks, or start workers
- **Command**: `/skill:backlog-refinement`

#### Phase 2: Processing (`backlog-process`)
- **Purpose**: Implement READY tasks from merged TODO.md, create task PRs
- **Input**: COMMITTED BacklogDocument (merged backlog PR from Phase 1)
- **Does**: Creates task worktrees, delegates to workers, verifies, publishes
- **Command**: `/skill:backlog-process`

### Why Split?

**Separation of concerns**:
1. Evaluation is documentation-heavy; implementation is code-heavy
2. User can review evaluation findings before committing to implementation
3. Each skill has focused responsibilities and clearer failure modes
4. Independent invocation allows re-running evaluation without touching implementation

### Roles

#### Refinement Skill (`backlog-refinement`)
- **Owns**: BacklogDocument analysis, evaluation findings, backlog PR creation
- **Creates**: `backlog/<session-id>` coordination branch with TODO.md changes only
- **Never**: Implements tasks, creates task worktrees, touches code files
- **Stops at**: Creates backlog PR for user review; interactive if no READY tasks

#### Process Skill (`backlog-process`)
- **Owns**: Task implementation coordination, worker delegation, task PR creation
- **Creates**: `agent/<TASK-ID>` branches for each READY task
- **Requires**: COMMITTED BacklogDocument (merged to master)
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
    subgraph "Phase 1: Refinement"
        A[Start /skill:backlog-refinement] --> B[Fetch origin/master]
        B --> C[Create backlog/<session-id> worktree]
        C --> D[Read TODO.md + AGENTS.md]
        D --> E[Evaluate ALL tasks]
        E --> F{READY tasks exist?}
        F -->|Yes| G[Commit TODO.md evaluation]
        F -->|No| H[Interactive mode: ask user]
        G --> I[Push backlog branch]
        I --> J[Create backlog PR]
    end
    
    J --> K[User reviews & merges]
    
    subgraph "Phase 2: Processing"
        K --> L[Start /skill:backlog-process]
        L --> M[Verify TODO.md is COMMITTED]
        M --> N[Identify READY tasks]
        N --> O[For each READY task]
        O --> P[Create agent/<TASK-ID> worktree]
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

### Phase 1: Evaluate Your Backlog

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
   - Adds evaluation findings to each task
   - Assigns status: READY, BLOCKED, NEEDS_CLARIFICATION, or NEEDS_BREAKDOWN
   - Commits TODO.md changes
   - Creates backlog PR for review

3. **If no READY tasks found**: Skill enters interactive mode and asks you to:
   - Answer clarification questions
   - Unblock dependencies
   - Approve task breakdown proposals
   - Edit TODO.md with missing information

4. **Review the backlog PR**: Check evaluation findings, approve or request changes

5. **Merge backlog PR**: Once merged, tasks are marked COMMITTED and ready for processing

### Phase 2: Implement READY Tasks

**Prerequisites**:
- Clean working directory
- TODO.md in master has merged evaluation (COMMITTED state)
- At least one task with status `READY`

**Steps**:

1. **Invoke process skill**:
   ```bash
   /skill:backlog-process
   ```

2. **What happens automatically**:
   - Verifies TODO.md has evaluation findings
   - Identifies all READY tasks
   - Processes each READY task sequentially:
     - Creates `agent/<TASK-ID>` worktree from frozen base
     - Delegates to isolated worker session
     - Verifies implementation against acceptance criteria
     - Commits changes and pushes branch
     - Creates task PR with validation results
     - Adds `@codex review` comment

3. **Review task PRs**: Check each PR's implementation and validation results

4. **Merge task PRs**: Once approved, merge to master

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

**Step 1**: User adds task to TODO.md:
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

### Refinement Phase States

| Status | Meaning | Transition To |
|--------|---------|---------------|
| `NEW` | Not evaluated yet | READY, NEEDS_CLARIFICATION, NEEDS_BREAKDOWN, BLOCKED |
| `READY` | Clear, testable, independently actionable | IN_PROGRESS (in processing phase) |
| `NEEDS_CLARIFICATION` | User decisions required | READY (after user responds) |
| `NEEDS_BREAKDOWN` | Too large/complex | READY (after split approved) |
| `BLOCKED` | Dependency/conflict prevents progress | READY (after blocker resolved) |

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

- **BacklogDocument**: TODO.md with lifecycle states (RAW → EVALUATED → COMMITTED → PROCESSING)
- **ReadyTask**: Task with status READY in a COMMITTED BacklogDocument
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
| **Dirty working tree** | Skill won't start | Commit or stash local changes first |
| **TODO.md not evaluated** | Process skill refuses to run | Run `/skill:backlog-refinement` first |
| **No READY tasks** | Refinement enters interactive mode | Answer questions, update TODO.md |
| **Worker fails validation** | Status: FAILED after 2 attempts | Preserve worktree, manual intervention needed |
| **GitHub API error** | Can't create/comment on PR | Check `gh auth status` |
| **Base commit drift** | Session base differs from master | Finish current session, start new one |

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
5. **Run skills in order**: Refinement first, then processing

### For Refinement Skill

1. **Evaluate exhaustively**: Check all tasks even if some are clearly blocked
2. **Document blockers clearly**: Specify what needs to change for READY status
3. **Don't skip interactive mode**: If no READY tasks, engage user for decisions
4. **TODO.md only**: Commit only evaluation changes, no code artifacts

### For Process Skill

1. **Verify COMMITTED state**: Don't process unmerged evaluations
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

### "Skill not found: backlog-refinement"

Ensure Pi is configured to find `.agents/skills/` directory. Check `pi --help` or configuration.

### "TODO.md lacks evaluation findings"

You must run `/skill:backlog-refinement` before `/skill:backlog-process`. The process skill requires a COMMITTED BacklogDocument.

### "No READY tasks found - entering interactive mode"

All tasks are blocked, need clarification, or need breakdown. Answer the questions presented or update TODO.md with missing information, then re-run refinement.

### Worker validation fails repeatedly

Check:
- Are validation tools installed? (`tofu`, `tfsec`, `checkov`, `ansible-lint`)
- Are credentials available for required services?
- Does the task have unclear acceptance criteria? (revisit refinement)

---

## References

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
