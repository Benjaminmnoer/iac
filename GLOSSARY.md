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
One independently resumable run of either refinement or processing. Each run has its own identity, **FrozenBase** and **CoordinationWorktree** when changes need recording.

### FrozenBase
The immutable revision of the default branch at the start of a **BacklogSession**. Each implementation in a processing session starts from that revision, without coordination changes.

### CompatibilityCheck
A check that a task authorized at the **FrozenBase** still matches current requirements, dependencies and pending work. An unrelated change alone does not invalidate the task.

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

**Dev Talos Cluster**:
A Talos Kubernetes cluster isolated from the production **TalosCluster**, used for **RuntimeValidation** before changes reach production.

### TrueNAS
Storage system providing block and file services (ZFS datastore, NFS/SMB shares). Used for persistent volumes, backups, and media storage.

**TrueNAS iSCSI storage**:
Block storage that the **TalosCluster** requests from **TrueNAS** on demand for individual persistent volumes, distinct from shared file storage such as SMB.

---

## Security

### SOPS
The tool used to encrypt sensitive values in manifests stored in Git. This is separate from how a running cluster stores secrets.

### GitOpsScope
The set of manifests for which FluxCD handles **SOPS** decryption.

---

## Workflow

### CoordinationWorktree
The isolated workspace for a **BacklogSession**’s tracking changes. Refinement updates only the **BacklogDocument**; processing may also move completed tasks to the archive.

### TaskWorktree
An isolated workspace for implementing one **ReadyTask** from the processing session's **FrozenBase**, separate from the **CoordinationWorktree** and other tasks.

### WorkerSession
One implementation or correction attempt for a **ReadyTask** in its **TaskWorktree**. The coordinator independently verifies the result.

### PublishPending (`PUBLISH_PENDING`)
A verified implementation whose push, PR creation or review request remains incomplete or unconfirmed. This is not an implementation failure.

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
