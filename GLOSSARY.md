# Glossary

Domain terminology for the homelab infrastructure-as-code project.

---

## Backlog Management

### OneShot
A clearly understood, independently actionable change that fits one session and can be implemented directly with explicit user approval. It is an alternative to a **BacklogTask**, not a task status.

### BacklogDocument
The project's record of planned work (`TODO.md`). Its lifecycle milestones are `RAW`, `EVALUATED`, `COMMITTED` and `PROCESSING`; a committed version can contain **BacklogTasks** at different stages of readiness.

### BacklogTask
A discrete unit of planned work in the **BacklogDocument** with a permanent identity, a desired outcome and acceptance criteria. A `NEW` task has not yet been evaluated.

### NeedsReview (`NEEDS_REVIEW`)
A previously evaluated **BacklogTask** whose scope, acceptance criteria, constraints or dependencies have materially changed. It needs reassessment, unlike `IN_REVIEW`, which means an implementation awaits PR review.

### ReadyTask
A **BacklogTask** whose current evaluation and `READY` status have been merged to `master`. It is clear, testable, independently actionable and sized for one PR.

### BacklogSession
A refinement + processing pair identified by a unique session ID (e.g., `20261221`). Creates:
- **Coordination branch**: `backlog/<session-id>` for TODO.md management
- **Task branches**: `agent/<TASK-ID>` for individual implementations

### FrozenBase
The Git SHA of `origin/master` when a BacklogSession starts. Task branches derive from this base to ensure reproducible work. Processing re-evaluates compatibility with current upstream before each delegation (see: **CompatibilityCheck**).

### CompatibilityCheck
Validation performed by `backlog-process` before delegating each task: verifies that `origin/master` hasn't changed significantly from the FrozenBase, re-reads BacklogDocument, and blocks if requirements or dependencies have drifted.

### RefinementOnly
A refinement session that produces no **ReadyTask** candidates and requires user input rather than a backlog PR.

---

## GitOps & FluxCD

### Controllers
Base deployment of infrastructure components in `infrastructure/controllers/`. Defines the minimal runnable state without application-specific configuration.

### Config
Application-specific configuration that makes controllers useful, stored in `infrastructure/config/` or `apps/<app>/`. References controller definitions but does not duplicate them.

### Kustomization
FluxCD Kustomization resource in `cluster/` that defines sync order and dependencies via `dependsOn`. Controls the deployment sequence of infrastructure components.

---

## Validation & Testing

### StaticAnalysis
Code-quality validation performed without runtime execution:
- **OpenTofu**: `tofu validate`, `tfsec`, `checkov`
- **Ansible**: `ansible-playbook --syntax-check`, `ansible-lint`
- **Kubernetes**: YAML validation, SOPS encryption verification

### RuntimeValidation
Verification requiring actual infrastructure state or API connectivity. Performed in safe environments with proper credentials. Not part of automated CI/PR blocking.

---

## Infrastructure Components

### ProxmoxHost
Bare metal host (`azeroth`) running Proxmox VE. Managed via OpenTofu `bpg/proxmox` provider. Hosts VMs and LXC containers.

### TalosCluster
Kubernetes control plane nodes running Talos OS (`jaina`). Declarative configuration managed via `talhelper`. Workload orchestrated by FluxCD.

### TrueNAS
Storage system providing block and file services (ZFS datastore, NFS/SMB shares). Used for persistent volumes, backups, and media storage.

---

## Security

### SOPS
Secrets encryption tool using GPG keys. Config defined in `cluster/.sops.yaml`. Public key stored in `cluster/.sops.pub.asc`. All Kubernetes secrets encrypted at rest.

### GitOpsScope
FluxCD decryption scope limiting SOPS decryption to paths under `apps/` and `infrastructure/`. Prevents credential exposure outside intended boundaries.

---

## Workflow

### CoordinationWorktree
Git worktree for managing the BacklogDocument during a BacklogSession. Path: `$repo.backlog-worktrees/backlog/<session-id>`. Contains only TODO.md changes.

### TaskWorktree
Git worktree for implementing individual tasks. Path: `$repo.backlog-worktrees/agent/<TASK-ID>`. Created from FrozenBase, isolated from other tasks and coordination changes.

### WorkerSession
An isolated Pi invocation (`run-worker.sh`) that implements a single ReadyTask in a TaskWorktree. Returns implementation report to coordinator for verification.

### PublishPending
Task status indicating verified commit exists but push, PR creation, or review request is incomplete. Intermediate state between implementation and `IN_REVIEW`.

---

## Files & Paths

| Path | Purpose |
|------|---------|
| `TODO.md` | BacklogDocument (task queue) |
| `docs/TODO-archive.md` | Completed tasks archive |
| `.agents/skills/backlog-add/` | Task creation and OneShot selection |
| `.agents/skills/backlog-refinement/` | Refinement skill |
| `.agents/skills/backlog-process/` | Processing skill |
| `terraform/azeroth/` | OpenTofu Proxmox configuration |
| `ansible/` | Ansible playbooks for VM config |
| `cluster/` | FluxCD Kustomizations |
| `infrastructure/controllers/` | Base infrastructure deployments |
| `infrastructure/config/` | Infrastructure-specific configuration |
| `apps/` | Self-contained application deployments |
