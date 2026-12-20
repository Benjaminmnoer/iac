# Backlog Workflow Documentation

This document describes the automated backlog management workflow for the IaC repository, including verification of infrastructure and usage examples.

## Overview

The backlog workflow enables fully automated task management from evaluation through PR creation with minimal human intervention:

```
User → TODO.md → Coordinator (evaluates) → Workers (implement) → PRs → GitHub Review
```

## Infrastructure Verification ✅

### Components Status

| Component | Location | Status | Description |
|-----------|----------|--------|-------------|
| **Coordinator Skill** | `.pi/skills/backlog/SKILL.md` | ✅ Present | Main orchestration logic |
| **Worker Launcher** | `.pi/skills/backlog/run-worker.sh` | ✅ Present | Spawns isolated worker sessions |
| **Worker Template** | `.pi/skills/backlog/worker.md` | ✅ Present | Worker agent instructions |
| **Test Suite** | `.pi/skills/backlog/run-worker.test.sh` | ✅ Present | Launcher validation tests |
| **Backlog File** | `TODO.md` | ✅ Present | Task tracking and evaluation |
| **Agent Skills** | `.agents/skills/` | ✅ Present | Domain-specific validations |

### Agent Validation Skills

| Skill | Location | Purpose |
|-------|----------|---------|
| `terraform-validation` | `.agents/skills/terraform-validation/` | OpenTofu validate, tfsec, checkov |
| `ansible-validation` | `.agents/skills/ansible-validation/` | Ansible syntax, ansible-lint |
| `kubernetes-manifest-validation` | `.agents/skills/kubernetes-manifest-validation/` | YAML validation, SOPS verification |

## Workflow Architecture

### Roles

#### Coordinator (This Skill)
- **Owns**: `TODO.md`, Git branches/worktrees, validation orchestration, commits, GitHub publishing
- **Never**: Implements tasks directly, modifies task worktree code, pushes to default branch
- **Commands**: `/skill:backlog`

#### Worker Agent
- **Owns**: Task implementation and testing in isolated worktree
- **Never**: Reads/modifies `TODO.md`, stages/commits changes, interacts with Git remotes or GitHub
- **Spawned by**: Coordinator via `run-worker.sh`

### Worktree Structure

```
$repo/                                    # Original checkout (master)
$repo.backlog-worktrees/                  # Isolated worktrees directory
├── backlog/<session-id>/                 # Coordination worktree (e.g., backlog/20261219T230000Z)
│   └── TODO.md                           # Only file modified here
└── agent/<TASK-ID>/                      # Task implementation worktrees
    └── [task files]                      # Actual code changes
```

### Session Lifecycle

```mermaid
graph TD
    A[Start Session] --> B[Fetch origin/master]
    B --> C[Create backlog/<session-id> worktree]
    C --> D[Read TODO.md + AGENTS.md]
    D --> E[Evaluate ALL tasks]
    E --> F{Tasks READY?}
    F -->|Yes| G[Checkpoint evaluation to TODO.md]
    F -->|No| H[Ask for clarifications]
    G --> I[Create agent/<TASK-ID> worktree]
    I --> J[Run worker via run-worker.sh]
    J --> K[Verify worker output]
    K --> L{Passes?}
    L -->|Yes| M[Commit + Push branch]
    L -->|No| N[Correction pass or FAIL]
    M --> O[Create/update PR]
    O --> P[Add @codex review comment]
    P --> Q[Next task or finish]
```

## Usage Guide

### Starting a New Session

1. **Ensure clean working directory**:
   ```bash
   git status  # Should show "nothing to commit, working tree clean"
   ```

2. **Invoke coordinator**:
   ```bash
   /skill:backlog
   ```

3. **Coordinator automatically**:
   - Fetches latest `origin/master`
   - Checks for existing sessions (resume if found)
   - Creates new `backlog/<timestamp>` branch if none exist
   - Evaluates all tasks in `TODO.md`
   - Updates evaluation status with findings

### Task Definition Format

Tasks must follow this format in `TODO.md`:

```markdown
### TASK-ID — Concise Title

- Status: READY  # or NEW, BLOCKED, etc.
- Depends on: None  # or comma-separated TASK-IDs

#### Description

Clear description of desired functionality. Include context and constraints.

#### Acceptance criteria

- Testable criterion 1
- Testable criterion 2
```

**Example**:
```markdown
### DEV-002 — Local verification scripts

- Status: READY
- Depends on: None

#### Description

Create manually executable test scripts wrapping existing validation tools in `.agents/skills/`. Scripts should produce clear output and exit codes for CI consumption.

#### Acceptance criteria

- Execute `test.sh tofu` runs tofu validate, tfsec, checkov
- Execute `test.sh ansible` runs syntax-check and ansible-lint
- Execute `test.sh k8s` validates YAML and SOPS encryption
- Exit code 0 on success, non-zero on failure
- Clear pass/fail output for each check
```

### Session Checkpoints

The coordinator checkpoints progress in these phases:

| Phase | Action | TODO.md Changes |
|-------|--------|-----------------|
| **Initialize** | Create session worktree | Set `Status: COMPLETE`, record session ID and base commit |
| **Evaluate** | Analyze all tasks | Add `#### Evaluation` sections with findings, questions, status updates |
| **Delegate** | Start worker for task | Set task `Status: IN_PROGRESS`, record attempt number |
| **Verify** | Check worker output | Update acceptance criteria results |
| **Publish** | Commit and PR | Record commit SHA, PR URL, set `Status: PUBLISH_PENDING` or `IN_REVIEW` |

### Worker Invocation Example

The coordinator spawns workers using:

```bash
bash "$repo/.pi/skills/backlog/run-worker.sh" "$repo" "$repo.backlog-worktrees/agent/$TASK_ID" "$TASK_ID" <<'ASSIGNMENT'
### DEV-002 — Local verification scripts

#### Description
Create manually executable test scripts...

#### Acceptance criteria
- Execute test.sh tofu runs tofu validate...
ASSIGNMENT
```

**Worker constraints**:
- Works ONLY in assigned worktree
- Cannot modify `TODO.md` or coordinate other tasks
- Leaves changes unstaged/uncommitted
- Returns structured report on completion

## GitHub Integration

### PR Creation

For each completed task:

1. **Branch naming**: `agent/<TASK-ID>` (e.g., `agent/DEV-002`)
2. **PR title format**: `<TASK-ID>: <descriptive title>`
3. **PR body includes**:
   - Task objective from TODO.md
   - Implementation summary
   - Acceptance criteria with results (✅/❌)
   - Validation results (commands + output)
   - Limitations or known issues

### Review Process

After PR creation, coordinator adds:

```text
@codex review
```

**Important**: This is a placeholder comment. The user manually reviews and merges PRs. Do not wait for Codex feedback or auto-respond to reviews.

## Task Status Transitions

```mermaid
stateDiagram-v2
    [*] --> NEW: Initial
    NEW --> READY: Evaluation complete, clear requirements
    NEW --> NEEDS_CLARIFICATION: Missing info
    NEW --> NEEDS_BREAKDOWN: Too large
    NEW --> BLOCKED: Dependency/conflict
    
    READY --> IN_PROGRESS: Worker started
    IN_PROGRESS --> PUBLISH_PENDING: Implementation verified
    IN_PROGRESS --> FAILED: Max attempts exceeded
    
    PUBLISH_PENDING --> IN_REVIEW: PR + comment created
    IN_REVIEW --> DONE: PR merged
    IN_REVIEW --> CLOSED: PR closed without merge
    
    NEEDS_CLARIFICATION --> READY: User provides info
    NEEDS_BREAKDOWN --> READY: Split approved
    BLOCKED --> READY: Dependency resolved
```

## Validation Requirements

Per `AGENTS.md`, all changes require validation:

### OpenTofu Changes (`terraform/`)
```bash
tofu init && tofu validate           # Syntax check
tfsec scan .                        # Security scan
checkov -d terraform/               # Compliance check
```

### Ansible Changes (`ansible/`)
```bash
ansible-playbook --syntax-check playbook.yaml  # Syntax
ansible-lint -c ansible/playbooks/.ansible-lint.yml playbook.yaml  # Linting
```

### Kubernetes Manifests (`apps/`, `infrastructure/`)
```bash
kubectl apply --dry-run=client -f manifest.yaml  # K8s validation (if kubectl available)
# SOPS verification: check for ENC[AES256_GCM markers in secrets
```

## Error Handling

### Common Issues

| Issue | Symptom | Resolution |
|-------|---------|------------|
| **Dirty working tree** | Coordinator won't start | Commit or stash local changes first |
| **Existing session found** | Auto-resume instead of new session | Complete or close existing backlog PR |
| **Worker fails validation** | `Status: FAILED` after 2 attempts | Preserve worktree, ask user for direction |
| **GitHub API error** | Can't create/comment on PR | Check `gh auth status`, network connectivity |
| **Base commit drift** | Session base differs from origin/master | Finish session, publish backlog PR, start new session |

### Recovery Procedures

1. **Interrupted coordination session**:
   ```bash
   git worktree list --porcelain  # Find active worktrees
   # Resume with /skill:backlog - will auto-detect and resume
   ```

2. **Interrupted worker**:
   - Worktree preserved at `$repo.backlog-worktrees/agent/<TASK-ID>/`
   - Changes remain unstaged
   - Coordinator can relaunch worker for same task

3. **Lost coordination state**:
   - Base commit recoverable from `TODO.md` evaluation section
   - PR history available on GitHub
   - Local worktrees contain actual changes

## Best Practices

### For Users

1. **Write clear task descriptions**: Include context, constraints, and specific requirements
2. **Define testable acceptance criteria**: Use bullet points, avoid ambiguity
3. **One concern per task**: Makes PRs easier to review and revert if needed
4. **Review backlog PR first**: Merged evaluation becomes source of truth

### For Coordinators

1. **Never modify original checkout**: All work in isolated worktrees
2. **Checkpoint frequently**: Commit `TODO.md` after each consequential operation
3. **Verify independently**: Don't trust worker reports blindly - rerun validations
4. **Preserve failed work**: Keep worktrees for manual rescue attempts

### For Workers

1. **Stay scoped**: Implement ONLY the assigned task, nothing more
2. **Follow AGENTS.md**: Use existing patterns and validation requirements
3. **Report accurately**: Include all validation commands and outputs
4. **Don't commit**: Leave staging/committing to coordinator

## Testing the Workflow

### Unit Tests for Launcher

```bash
bash .pi/skills/backlog/run-worker.test.sh  # Validates run-worker.sh logic
```

### Integration Test (Manual)

1. Create test task in `TODO.md`:
   ```markdown
   ### TEST-001 — Test workflow task
   
   - Status: READY
   - Depends on: None
   
   #### Description
   This is a test task to verify the workflow infrastructure.
   
   #### Acceptance criteria
   - Create this file: docs/workflow-test.txt
   - Content should say "workflow verified"
   ```

2. Run coordinator: `/skill:backlog`

3. Verify after completion:
   - Worktree exists at `$repo.backlog-worktrees/agent/TEST-001/`
   - File created: `docs/workflow-test.txt`
   - Branch pushed: `agent/TEST-001`
   - PR created with title "TEST-001: Test workflow task"

## Changelog

### Session 20261219T230000Z (DEV-001)
- Initial verification of backlog workflow infrastructure
- Documented all components and their locations
- Created this usage guide
- Verified `run-worker.sh` includes input validation, worktree checks, and Pi CLI dependency
- Confirmed agent skills exist for terraform, ansible, and kubernetes validation

## References

- **Coordinator Skill**: `.pi/skills/backlog/SKILL.md`
- **Worker Launcher**: `.pi/skills/backlog/run-worker.sh`
- **Agent Guidelines**: `AGENTS.md`
- **Validation Skills**: `.agents/skills/`
- **Repository README**: `README.md`
