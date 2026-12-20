# Development backlog

Add tasks under **Tasks** using a unique `### ID — Title` heading and a description.
The outline and `TASK-XXX` placeholders are examples, not runnable tasks. See the
[backlog workflow](README.md#development-backlog) for all fields and usage. Keep
original requirements and user answers; the coordinator appends findings and state.

## Evaluation

- Status: COMPLETE
- Session: 20261219T230000Z
- Target branch: master
- Base commit: a342ec3f08222d863c5d153f33f4ff41f04f70cc
- Evaluated against: a342ec3f08222d863c5d153f33f4ff41f04f70cc (origin/master)
- Last evaluated: 2026-12-19T23:30:00Z
- User clarifications received: Yes

## Task outline

### TASK-XXX — Task name

- Status: NEW
- Depends on: None

#### Description

Describe the desired functionality.

#### Acceptance criteria

- Describe the expected behaviour.

---

## Tasks

### DEV-001 — Implement a new workflow for development

- Status: IN_REVIEW
- Depends on: None
- Implementation SHA: e113555
- PR: #14 https://github.com/Benjaminmnoer/iac/pull/14
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/14#issuecomment-7886728732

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

**Architecture analysis**: Workflow infrastructure exists in `.pi/skills/backlog/`:
- `SKILL.md` - coordinator instructions
- `run-worker.sh` - worker launcher script

**Implementation plan**: Verify existing skills match described workflow, document gaps/improvements, create example usage docs, verify TODO.md structure supports workflow.

#### Implementation

**Verification Results:**

✅ **Infrastructure verified complete:**
- Coordinator Skill: `.pi/skills/backlog/SKILL.md` (81 lines)
- Worker Launcher: `.pi/skills/backlog/run-worker.sh` (executable, with input validation)
- Worker Template: `.pi/skills/backlog/worker.md` (15 lines)
- Test Suite: `.pi/skills/backlog/run-worker.test.sh`
- Agent Validation Skills: `terraform-validation`, `ansible-validation`, `kubernetes-manifest-validation`
- Git/GH setup: User configured, gh CLI authenticated

✅ **Documentation created:** `docs/backlog-workflow.md` (11.5KB)
- Complete workflow architecture documentation
- Usage guide with examples
- Task definition format specification
- Validation requirements per AGENTS.md
- Error handling and recovery procedures
- Best practices for users/coordinators/workers

**Acceptance Criteria Results:**
- ✅ "Easy to start workflow with developer out of the loop" - Documented `/skill:backlog` invocation with auto-fetch, session management, task evaluation
- ✅ "Once workflow is complete, a series of PRs available to review" - Documented PR creation flow with branch naming, title format, body content, and @codex review comment

**Validation:**
- All infrastructure components verified present and executable
- Documentation provides complete usage examples
- TODO.md structure confirmed compatible with workflow

---

### DEV-002 — Local verification

- Status: READY
- Depends on: None

#### Description

The current repository holds a few verification scripts hidden behind agent skills. These verifications should be more in-grained into the development cycle and a requirement for PR to be closed. Much of the current testing is done when deployments are made. Create different levels of tests

#### Acceptance criteria

- Manually executable tests that can be invoked by any CI pipeline on PR review
- Tests focused on implementation, not CI hooking up

#### Evaluation

**User decision**: Manually executable tests only, no pre-commit hooks or GitHub Actions integration yet.

**Existing infrastructure**:
- `.agents/skills/terraform-validation` - tofu validate, tfsec, checkov
- `.agents/skills/ansible-validation` - ansible-playbook --syntax-check, ansible-lint
- `.agents/skills/kubernetes-manifest-validation` - YAML validation, SOPS verification

**Implementation plan**: Create executable test scripts that wrap existing validation tools with clear output and exit codes for CI consumption.

---

### DEV-003 — Continuous integration

- Status: BLOCKED
- Depends on: INFRA-001

#### Description

Implement relevant CI pipeline for this repo

#### Acceptance criteria

- CI pipeline configured for self-hosted GitLab server
- Integration with manually executable tests from DEV-002

#### Evaluation

**User decision**: Keep dependency on INFRA-001 (self-hosted GitLab). Will use GitLab CI after git server is deployed.

**Blocked reason**: Requires INFRA-001 (GitLab CE deployment) to be completed first.

---

### DEV-004 — Static analysis enforcement

- Status: BLOCKED
- Depends on: DEV-003

#### Description

Static analysis of configuration should be performed on every PR. If unacceptable findings, block PR

#### Acceptance criteria

- High and Critical severity findings block PR merge

#### Evaluation

**User decision**: Block threshold = HIGH and CRITICAL severity findings only.

**Tools to integrate**:
- tfsec (terraform security)
- checkov (IaC compliance)
- ansible-lint (Ansible best practices)
- kubernetes manifest validation

**Blocked reason**: Requires DEV-003 (CI pipeline) to be implemented first.

---

### INFRA-001 — Self-hosted Git server

- Status: READY
- Depends on: None

#### Description

Previous implementation in this repo was OneDev. Analyze and present options for self-hosted git server solution, then implement chosen technology (GitLab CE preferred but analyze alternatives).

#### Acceptance criteria

- Analysis document comparing git server options
- GitLab CE deployed to homelab infrastructure
- Migration path from GitHub documented
- SSO/integration with existing services considered

#### Evaluation

**User decision**: Migrate to GitLab CE, but first analyze alternatives (OneDev comparison, Gitea/Forgejo).

**Implementation plan**:
1. Research phase: Compare GitLab CE, Gitea/Forgejo, OneDev
2. Create analysis document in `docs/git-server-analysis.md`
3. Deploy GitLab CE to cluster (Helm chart)
4. Document GitHub migration process

---

### INFRA-002a — Prometheus deployment

- Status: READY
- Depends on: None

#### Description

Deploy Prometheus for metrics collection across Kubernetes cluster, Talos nodes, Proxmox host, and applications.

#### Acceptance criteria

- Prometheus Helm chart deployed in infrastructure namespace
- Node Exporter collecting metrics from all K8s nodes (Talos)
- Proxmox node exporter configured
- Application metrics scraping configured
- Data retention appropriate for homelab

---

### INFRA-002b — Grafana deployment

- Status: READY
- Depends on: None

#### Description

Deploy Grafana for visualization and dashboards.

#### Acceptance criteria

- Grafana Helm chart deployed
- Prometheus data source configured
- Dashboards for: K8s cluster, Talos nodes, Proxmox, applications
- HTTPRoute configured for access via gateway

---

### INFRA-002c — Loki deployment

- Status: READY
- Depends on: None

#### Description

Deploy Loki for log aggregation with Grafana integration.

#### Acceptance criteria

- Loki and Promtail deployed via Helm
- K8s pod logs being collected
- Talos system logs accessible
- Grafana Loki datasource configured
- Log dashboards created

---

### INFRA-002d — Alerting configuration

- Status: READY
- Depends on: INFRA-002a, INFRA-002b

#### Description

Configure alerting with Discord webhook integration or suggest better privacy-oriented alternatives.

#### Acceptance criteria

- AlertManager deployed and integrated with Prometheus
- Discord webhook configured for notifications
- Basic alerting rules defined (node down, pod crashlooping, disk space)
- Privacy considerations documented

---

### INFRA-003 — Talos machine configuration in git

- Status: READY
- Depends on: None

#### Description

Store Talos cluster machine configuration in git using Sidero Labs recommended method (talhelper). Keep secrets encrypted with SOPS.

#### Acceptance criteria

- talhelper configured for declarative Talos config generation
- Machine configs stored in git under `talos/` directory
- secrets.json encrypted with SOPS
- Cluster configuration (cluster.yaml) stored in git
- Documentation for bootstrap and upgrade workflows

#### Evaluation

**User decision**: Use Sidero Labs built-in method (talhelper is the recommended tool for declarative Talos config).

**Implementation plan**: 
1. Install talhelper CLI
2. Configure cluster.yaml with current jaina node specs
3. Generate machine configs with SOPS encryption for secrets
4. Document deployment and upgrade process

---

### BCK-001 — Backup solution for Postgres

- Status: READY
- Depends on: None

#### Description

CNPG must create regular backups to TrueNAS. Three databases need backup: harbor, onedev, vaultwarden (defined in `infrastructure/config/postgres/databases.yaml`). Suggest and implement best protocol for TrueNAS integration. Backup testing strategy must also be described.

#### Acceptance criteria

- Backup configuration implemented with recommended TrueNAS protocol
- Automated backups running per CNPG backup schedules
- Restore procedures documented and verified functional
- Backup retention policy defined

#### Evaluation

**TrueNAS protocol recommendations**:
- **Option 1 (Recommended)**: S3-compatible storage via MinIO on TrueNAS - CNPG has native S3 support
- **Option 2**: NFS share with `wal-g` tool for backups
- **Option 3**: Direct CIFS/SMB (less ideal, performance concerns)

**Databases to backup**: harbor, onedev, vaultwarden (all in shared-pg-cluster)

---

### APP-001 — Implement media stack

- Status: READY
- Depends on: None

#### Description

Implement the arr stack and relevant downloaders by following the guide from https://trash-guides.info/. The entire stack should be contained in a namespace called `media`. Download target is on TrueNAS. Suggest best protocol for this.

#### Acceptance criteria

- Arr stack deployed (Sonarr, Radarr, Lidarr, Readarr as applicable)
- Download client deployed (qBittorrent or similar)
- All services in `media` namespace
- TrueNAS storage mounted with recommended protocol
- HTTPRoute configured for web access
- Follow trash-guides.info best practices

#### Evaluation

**TrueNAS storage protocol recommendation**: NFS (best performance for media serving, well-supported by arr apps in containers)

**Implementation plan**: 
1. Create media namespace
2. Configure TrueNAS NFS share
3. Deploy storage class/PVC for media data
4. Deploy arr stack per trash-guides.info
5. Configure HTTPRoutes

---

### APP-002 — Home assistant in k8s

- Status: READY
- Depends on: None

#### Description

HAOS is currently hosted in azeroth proxmox. Move to jaina Talos node with ZigBee connector (Sonoff Gateway ZigBee 3.0 USB). Suggest migration method and implement FluxCD structure in `apps/homeassistant/`. Migrate existing data from Proxmox VM.

#### Acceptance criteria

- Home Assistant Container deployed in K8s (not HAOS)
- Sonoff ZigBee USB device passthrough configured
- Existing configuration migrated from Proxmox VM
- HTTPRoute configured for access
- Persistent storage for configurations and media

#### Evaluation

**Migration considerations**:
- HA Container loses add-on ecosystem - need alternatives for Z-wave JS, Samba share, etc.
- ZigBee USB passthrough requires privileged pod or device plugin
- Data migration: export config from VM, import to PVC in K8s

**Implementation plan**:
1. Create apps/homeassistant/ FluxCD structure
2. Configure USB device passthrough for Sonoff ZigBee (/dev/ttyUSB*)
3. Migrate existing configuration.yaml and addons data
4. Deploy via Helm or plain deployment with configmaps

---

### MISC-001 — API configuration automation

- Status: READY
- Depends on: None

#### Description

Multiple elements of the homelab (Harbor, TrueNAS, Home Assistant, etc.) are only configurable through API and not through declarative K8s resources. Investigate a shared method to run these configurations after services are provisioned. Ansible is already being used and might be the obvious solution for these API calls.

#### Acceptance criteria

- Shared automation method documented
- Ansible playbooks created for: Harbor projects/quota, TrueNAS datasets/shares, Home Assistant API config
- Integration point with FluxCD defined (Helm hooks? External tool?)
- Credential storage via SOPS secrets

#### Evaluation

**Recommended approach**: Ansible playbooks triggered via:
1. Helm hooks (post-install/upgrade) for simple configs
2. Flux Kustomize generators for complex scenarios
3. Manual execution for one-time setups

**Services needing API config**:
- Harbor: project creation, quota management, robot accounts
- TrueNAS: dataset creation, NFS/SMB share configuration
- Home Assistant: add-on alternatives, API token setup
