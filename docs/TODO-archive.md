# Backlog archive

## Tasks

### DEV-001 — Implement a new workflow for development

- Status: DONE
- Depends on: None
- Implementation SHA: e1135553e93c1bf3ba9abf2cba9a63cd9eba8d2f (merged as 4f7a6934184ed1d350cf3aad3aeda2f1360b5553)
- PR: #14 https://github.com/Benjaminmnoer/iac/pull/14 (MERGED)
- Merged: 2026-12-20T12:38:21Z

#### Description

A new workflow must be created, using this TODO.md as the main progress tracker.
The agent then takes each individual task, analyzes if the task is in a workable condition. The entire todo file must be analyzed before progressing to task implementation. For each task, a new git worktree is created for that specific task and the agent works until the  task is done. The agent then pushes the code to a remote branch and a pr is created. On the pr, the agent then adds the comment "@codex review", so a review process from Codex is started. PR will be closed manually once I have reviewed.
If task is not in a workable condition, either because it requires clarifications are needs to be further broken down, those comments are added to todo.md. General State of tasks is tracked in todo.md, including links to pr.

Suggest structure of todo.md, prompt to agent and if any agent skills are needed for this.

#### Acceptance criteria

- Easy to start workflow with developer out of the loop.
- Once workflow is complete, a series of PRs available to review

#### Evaluation

**User decision**: [B] Keep as documentation task to verify end-to-end workflow works.

**Architecture analysis**: Workflow infrastructure split into two skills in `.agents/skills/`:
- `backlog-refinement/` — Task evaluation and analysis skill
- `backlog-process/` — Implementation coordination skill with worker launcher

**Implementation plan**: Verify existing skills match described workflow, document gaps/improvements, create example usage docs, verify TODO.md structure supports workflow.

#### Implementation

**Verification Results:**

✅ **Infrastructure verified complete:**
- Refinement Skill: `.agents/skills/backlog-refinement/SKILL.md`
- Process Skill: `.agents/skills/backlog-process/SKILL.md`
- Worker Launcher: `.agents/skills/backlog-process/run-worker.sh` (executable, with input validation)
- Worker Template: `.agents/skills/backlog-process/worker.md`
- Validation scripts now live in `tests/`.
- Domain Model: `GLOSSARY.md` created
- Git/GH setup: User configured, gh CLI authenticated

✅ **Documentation created:**
- `docs/backlog-workflow.md` (17KB) — Complete workflow architecture documentation
  - Two-phase process description (refinement → processing)
  - Usage guide with examples
  - Task definition format specification
  - Validation requirements per AGENTS.md
  - Error handling and recovery procedures
  - Best practices for users/refinement/process/workers
- `GLOSSARY.md` (5KB) — Domain terminology definitions

**Acceptance Criteria Results:**
- ✅ "Easy to start workflow with developer out of the loop" - Documented `/skill:backlog-refinement` and `/skill:backlog-process` invocations with two-phase workflow
- ✅ "Once workflow is complete, a series of PRs available to review" - Documented backlog PR (refinement) + task PRs (processing) flow with branch naming, title format, body content, and @codex review comment

**Validation:**
- All infrastructure components verified present and executable
- Documentation provides complete usage examples for both skills
- TODO.md structure confirmed compatible with workflow
- Domain model established in GLOSSARY.md

---

### INFRA-002a — Prometheus deployment

- Status: DONE
- Depends on: None
- Implementation SHA: 790eee873d39596677d876e37b12cfa789f2f492 (merged as bfbada0d94778da80b6af388f4ac8f22abde80f4)
- PR: #17 https://github.com/Benjaminmnoer/iac/pull/17 (MERGED)
- Merged: 2026-12-20T21:14:47Z
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/17#issuecomment-7887229045

#### Description

Deploy Prometheus for metrics collection across Kubernetes cluster, Talos nodes, Proxmox host, and applications.

This entry tracks the original merged deployment configuration, which uses
`local-path`. The later iSCSI requirement is tracked separately in INFRA-005.
The merge is not a new verification of live metrics collection.

#### Implementation

**Created Files:**
- `infrastructure/controllers/prometheus/namespace.yaml` - Namespace for Prometheus stack
- `infrastructure/controllers/prometheus/repository.yaml` - HelmRepository for prometheus-community charts
- `infrastructure/controllers/prometheus/release.yaml` - HelmRelease with kube-prometheus-stack v67.0.0
- `infrastructure/controllers/prometheus/kustomization.yaml` - Kustomize manifest
- Updated `infrastructure/controllers/kustomization.yaml` to include prometheus

**Configuration Highlights:**
- Chart: kube-prometheus-stack v67.0.0 (includes Prometheus, AlertManager, Grafana, Node Exporter)
- Grafana disabled (will be deployed separately as INFRA-002b)
- AlertManager disabled (custom alerting will be configured in INFRA-002d)
- Data retention: 15 days, max size 5GB
- Storage: 10Gi local-path PVC
- Resource limits: 1Gi memory, 500m CPU
- Includes ServiceMonitor and PodMonitor support for application metrics discovery

**Architecture:**
- Prometheus deployed as infrastructure controller (not app)
- Monitors Kubernetes cluster components via ServiceDiscovery
- Ready to scrape applications with ServiceMonitor annotations
- Talos controlplane scraping configured (etcd metrics)

#### Acceptance criteria

- Prometheus Helm chart deployed in infrastructure namespace
- Node Exporter collecting metrics from all K8s nodes (Talos)
- Proxmox node exporter configured
- Application metrics scraping configured
- Data retention appropriate for homelab

#### Evaluation history

The later requirement for dynamically provisioned TrueNAS iSCSI storage was
flagged for reassessment because it changes the storage class and requires PVC
replacement. INFRA-005 now owns that change, including the dependency on
INFRA-004, preservation of capacity and retention, and no metrics history migration.

---
