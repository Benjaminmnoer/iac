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
- Last evaluated: 2026-12-19T23:00:00Z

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

- Status: READY
- Depends on: None

#### Description

A new workflow must be created, using this TODO.md as the main progress tracker.
The agent then takes each individual task, analyzes if the task is in a workable condition. The entire todo file must be analyzed before progressing to task implementation. For each task, a new git worktree is created for that specific task and the agent works until the  task is done. The agent then pushes the code to a remote branch and a pr is created. On the pr, the agent then adds the comment "@codex review", so a review process from Codex is started. PR will be closed manually once I have reviewed.
If task is not in a workable condition, either because it requires clarifications are needs to be further broken down, those comments are added to todo.md. General State of tasks is tracked in todo.md, including links to pr.

Suggest structure of todo.md, prompt to agent and if any agent skills are needed for this.

#### Acceptance criteria

- Easy to start workflow with developer out of the loop.
- Once workflow is complete, a series of PRs available to review

#### Evaluation

**Architecture analysis**: The requested workflow (TODO.md as backlog coordinator + git worktrees per task + PR creation + @codex review comment) matches the current skill infrastructure in `.pi/skills/backlog/`. The `SKILL.md` already contains detailed coordination instructions, and `run-worker.sh` exists for spawning worker sessions.

**Implementation findings**:
- TODO.md structure: Already defined with Evaluation section (Status, Session, Target branch, Base commit) and Task template with ID, Title, Description, Acceptance criteria sections
- Agent skills: Already exist in `.agents/skills/` (terraform-validation, ansible-validation, kubernetes-manifest-validation) and `.pi/skills/backlog/` (coordinator skill + worker launcher)
- GitHub integration: Repository is connected to GitHub (Benjaminmnoer/iac), gh CLI authenticated, PR workflow ready

**Constraints**: None identified. Workflow aligns with existing AGENTS.md guidelines.

**Sizing**: This is a meta-task about the workflow itself. The workflow infrastructure already exists in `.pi/skills/backlog/`. The task asks to "suggest structure" - which has been implemented. Marking as READY for documentation finalization or closure as "already implemented".

**Questions and blockers**: 
- Is this task asking to implement something new, or confirm the existing implementation is adequate?
- If confirming existing setup: what specific documentation or verification is expected?

---

### DEV-002 — Local verification

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

The current repository holds a few verification scripts hidden behind agent skills. These verifications should be more in-grained into the development cycle and a requirement for PR to be closed. Much of the current testing is done when deployments are made. Create different levels of tests

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Architecture analysis**: Repository already has validation infrastructure:
- `.agents/skills/` contains terraform-validation, ansible-validation, kubernetes-manifest-validation
- `terraform/.tfsec.yml` and `terraform/.checkov.yml` exist for security scanning
- `ansible/playbooks/.ansible-lint.yml` exists for linting

**Missing information**:
1. What "different levels of tests" are expected? Unit/integration/e2e? Pre-commit hooks? GitHub Actions workflows?
2. What specific verifications should block PR closure? Current skills exist but aren't enforced anywhere (no CI/CD pipeline)
3. Which "agent skills" need to be exposed or integrated differently?

**Dependencies**: Likely needs DEV-003 (CI pipeline) for enforcement, but can work independently as local scripts/hooks.

**Sizing**: Unclear scope without clarification on test levels and enforcement mechanism.

**Questions and blockers**:
- What test levels are expected? (pre-commit hooks, GitHub Actions, both?)
- Should these run automatically on PR or require manual trigger?
- Which existing validations need to be promoted to "blocking" status?

---

### DEV-003 — Continuous integration

- Status: BLOCKED
- Depends on: INFRA-001

#### Description

Implement relevant CI pipeline for this repo 

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Missing information**:
1. What CI system? (GitHub Actions, GitLab CI, self-hosted runner?)
2. What jobs should run? (validation from DEV-002, security scanning, deployment triggers?)
3. What are "relevant" CI requirements for this repository?

**Dependencies**: Blocked on INFRA-001 per task definition, but INFRA-001 itself needs clarification. Dependency chain unclear.

**Sizing**: Cannot size without understanding scope and CI platform choice.

**Questions and blockers**:
- Which CI platform should be used? (GitHub Actions seems natural given GitHub repo)
- What specific validation jobs are needed?
- Why does this depend on INFRA-001 (self-hosted git server)? Are we migrating from GitHub?

---

### DEV-004 — Continuous integration

- Status: BLOCKED
- Depends on: DEV-003

#### Description

Static analysis of configuration should be performed on every PR. If unacceptable findings, block PR 

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Architecture analysis**: Static analysis tools already configured:
- tfsec (`terraform/.tfsec.yml`)
- checkov (`terraform/.checkov.yml`)
- ansible-lint (`ansible/playbooks/.ansible-lint.yml`)
- Skills exist in `.agents/skills/` to run these validations

**Missing information**:
1. What constitutes "unacceptable findings"? (any warning vs. only errors vs. specific severity thresholds)
2. Which static analysis tools should be used? (tfsec, checkov, ansible-lint, odoctl, kubeval, others?)
3. Should this integrate with CODEOWNERS for required approvals?

**Dependencies**: Blocked on DEV-003 (CI pipeline implementation). Cannot enforce PR blocking without CI system.

**Sizing**: Depends on tool selection and enforcement policy from clarification.

**Questions and blockers**:
- What severity threshold blocks a PR?
- Which tools should be mandatory?
- Should all findings block or only specific categories (e.g., security vs. style)?

---

### INFRA-001 - Self hosted gitserver 

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Previous implementation In This repo was one dev. In the backlog readiness check, analyze and present options. When chosen, rewrite task description so it fits specific tech

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Architecture analysis**: Repository is currently on GitHub (`origin	git@github.com:Benjaminmnoer/iac.git`). Task mentions "previous implementation was one dev" which suggests either Gitea, GitLab, or similar self-hosted solution was considered but removed.

**Missing information**:
1. What git server options should be analyzed? (Gitea, Forgejo, GitLab CE, Self-hosted GitHub Enterprise Server?)
2. What are the requirements? (SSO, CI/CD, storage, backup, resource constraints?)
3. Why migrate from GitHub? (cost, control, learning objective, feature requirements?)
4. Should this be deployed to existing Talos cluster or new infrastructure?

**Sizing**: Analysis phase is small; full implementation depends on chosen solution. May need splitting into: INFRA-001a (analysis/selection), INFRA-001b (deployment).

**Questions and blockers**:
- What are the constraints for git server selection? (memory, storage, complexity)
- Is migration from GitHub actually desired, or should options include keeping GitHub?
- Should this integrate with existing Harbor registry?

---

### INFRA-002 - Monitoring and metrics setup

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Need metrics server and dashboarding tool. E.g. promotheus and grafana. Analyze possibilities, suggest setup and rewrite task/split into multiple as needed.

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Architecture analysis**: README.md "Core stack" shows Observability as "TBD". No monitoring infrastructure exists in current codebase (no Prometheus/Grafana deployments in `infrastructure/` or `apps/`).

**Missing information**:
1. What systems need monitoring? (Talos nodes, Kubernetes cluster, Proxmox host, VMs/services?)
2. Long-term storage needs? (Prometheus + Thanos, Cortex, VictoriaMetrics?)
3. Alerting requirements? (AlertManager integration, notification channels?)
4. Specific dashboards needed? (node metrics, application metrics, log aggregation?)

**Split recommendation**:
- INFRA-002a: Prometheus deployment (metrics collection)
- INFRA-002b: Grafana deployment (visualization + dashboards)
- INFRA-002c: AlertManager setup (alerting rules and notifications)
- Possibly separate tasks for Loki/Plumberg if log aggregation desired

**Sizing**: Requires analysis phase first, then likely split into 3+ tasks. Cannot implement as single unit.

**Questions and blockers**:
- What monitoring scope? (infrastructure only, or application metrics too?)
- Retention requirements for metrics?
- Alerting channels needed? (email, Slack, push notifications?)
- Should logs be aggregated too (Loki)?

---

### INFRA-003 - Talos machine configuration in git

- Status: NEEDS_BREAKDOWN
- Depends on: None

#### Description

The only part of the homelab not stored in git is the machine configuration of Talos nodes. Implement method for storing config in git while keeping secrets secret

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Architecture analysis**: README.md mentions this as "Future Work: Talos Configuration as Code". Talos uses `talosctl generate config` to produce machine configurations. Secrets (secrets.json) must be encrypted. SOPS is already configured in `cluster/.sops.yaml`.

**Missing information**:
1. Current Talos setup method? (bootstrapped manually, talhelper, or other?)
2. Node count and topology? (current README mentions "jaina" as single Talos node)
3. Upgrade strategy requirements? (manual vs automated via Flux)

**Split recommendation**:
- INFRA-003a: Implement talhelper for declarative Talos configuration generation
- INFRA-003b: Integrate SOPS encryption for secrets.json and certificates
- INFRA-003c: Bootstrap/upgrade workflow documentation
- INFRA-003d: Flux integration for config-driven upgrades (optional)

**Dependencies**: None, but benefits from existing SOPS setup in `cluster/.sops.yaml`.

**Sizing**: Should be split into 3-4 tasks. talhelper is the standard tool; SOPS integration already partially exists.

**Questions and blockers**:
- Should I confirm use of `talhelper` (declarative Talos config via Helm/Kustomize)?
- How many Talos nodes exist currently?
- Are there existing machine configs that need to be imported, or is this greenfield?

---

### BCK-001 — Backup solution for Postgres

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

CNPG must create regular backups to Truenas. 
Backup testing strategy must also be described

#### Acceptance criteria

- Backup/restore procedures verified functional

#### Evaluation

**Architecture analysis**: CNPG (CloudNativePG) is mentioned but no deployment exists in `infrastructure/` or `apps/`. TrueNAS VM exists in `terraform/azeroth/truenas.tf`. Harbor uses Postgres (`apps/harbor/harbor-postgres-secret.yaml`). Vaultwarden also has Postgres (`apps/vaultwarden/postgres-secret.yaml`).

**Missing information**:
1. Which Postgres instances need backing up? (Harbor, Vaultwarden, separate CNPG clusters?)
2. Is CNPG deployed yet or needs deployment first?
3. TrueNAS integration method? (NFS, S3-compatible minio on TrueNAS, direct CIFS?)
4. Backup frequency and retention requirements?
5. What is "verified functional"? (manual restore test, automated testing, documented procedure?)

**Dependencies**: May need CNPG deployment task first if not yet deployed.

**Sizing**: Unclear without knowing current Postgres/CNPG state. Could be split into: CNPG setup (if needed), backup configuration, restore testing documentation.

**Questions and blockers**:
- Is CloudNativePG already deployed? If not, is that scope of this task?
- Which databases specifically need backup?
- What TrueNAS share/protocol should be used?
- What constitutes "verified functional" - manual test or automated?

---

### BCK-002 — Backup persistent volumes

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Describe a task with intentionally incomplete requirements.

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Architecture analysis**: Task explicitly states "intentionally incomplete requirements". This appears to be either a test entry or placeholder that needs replacement.

**Missing information**:
1. What persistent volumes need backup? (Which applications use PVCs?)
2. Backup solution? (Velero, restic-integration, k8up, other?)
3. Destination? (TrueNAS, external storage?)
4. Retention policy?

**Sizing**: Cannot size with intentional gaps in requirements.

**Questions and blockers**:
- Is this entry meant to be deleted/replaced with actual requirements?
- If keeping: what specific volumes/applications need backup?
- Which backup tool should be used?

---

### TASK-XXX — Task name

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Describe the desired functionality.

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Finding**: This is a template/placeholder entry from TODO.md outline, not a real task. Should be removed from active backlog or replaced with actual requirements.

**Recommendation**: Delete this entry or provide actual task content.

---

### APP-001 — Implement arr stack

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Describe the desired functionality.

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Finding**: Empty template entry with no actual requirements. "arr stack" typically refers to Sonarr, Radarr, Lidarr, Readarr (media download automation), but no details provided.

**Missing information**:
1. Which arr apps specifically? (Sonarr, Radarr, etc.)
2. Storage integration? (TrueNAS SMB/NFS mount?)
3. Download client integration? (qBittorrent, Deluge?)
4. Proxy/gateway setup? (via Cilium Gateway like other apps?)

**Sizing**: Cannot size without requirements. Would likely need separate tasks per application or single task with Helm chart configuration.

**Questions and blockers**:
- Which arr applications are needed?
- What storage backend should they use?
- Download client preferences?
- User interface access method? (HTTPRoute like other apps?)

---

### APP-002 — Home assistant in k8s

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

HAOS is currently hosted in azeroth proxmox. I want to move it to the jaina Talos node, where I will put the ZigBee connector. Suggest method for migration and implement fluxcd structure in apps/homeassistant/

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Architecture analysis**: 
- Current: Home Assistant OS running as VM on Proxmox (azeroth) per README
- Target: Kubernetes deployment on Talos node (jaina) with ZigBee hardware passthrough
- Pattern: Should follow existing `apps/` structure (HelmRelease + HTTPRoute + namespace + kustomization)

**Missing information**:
1. Which HA deployment method? (Home Assistant Container, not HAOS since that's full OS)
2. ZigBee connector model? (affects device passthrough configuration)
3. Persistent data migration plan from current VM?
4. Network requirements? (host network, specific ports?)

**Migration considerations**:
- Home Assistant Container (Docker-based) can run in K8s but loses add-on ecosystem
- ZigBee requires USB device passthrough to pod (needs privileged container or device plugin)
- Existing data (`configuration.yaml`, addons data) needs migration from VM to PVC

**Sizing**: Moderate complexity due to hardware passthrough and data migration. Single task appropriate if requirements clarified.

**Questions and blockers**:
- Confirm: Home Assistant Container deployment in K8s (not HAOS)?
- What ZigBee USB device? (for device path in container)
- Should I research and propose specific migration method, or wait for user preference?
- Any existing add-ons that need to be replaced with K8s-native alternatives?

---

### MISC-001 — API configuration

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Multiple elements of the homelab (Harbor, TrueNAS, Home assistant etc) is only configurable through API and not through declarative k8s

#### Acceptance criteria

- Describe the expected behaviour.

#### Evaluation

**Finding**: Vague description without specific requirements. "API configuration" could mean:
1. External Secrets Operator to sync API-driven configs into K8s secrets
2. Custom controllers/webhooks for reconciliation
3. Ansible playbooks triggered by Flux
4. CronJobs that call APIs periodically
5. Documentation of manual API procedures

**Architecture analysis**: Some declarative configs exist (Harbor, Vaultwarden use HelmRelease). Non-declarative needs likely include: TrueNAS dataset creation, Harbor project/quota management, dynamic DNS updates, etc.

**Missing information**:
1. Which specific services need API-driven configuration?
2. What configurations need to be managed? (datasets, users, quotas, firewall rules?)
3. Preferred solution pattern? (External Secrets, Ansible, custom controllers, manual docs?)
4. Authentication/credential storage method for API calls?

**Sizing**: Cannot size without scope. May need splitting by service or by implementation pattern.

**Questions and blockers**:
- Which specific services and configurations are in scope?
- What's the preferred approach? (External Secrets Operator, Ansible automation, Flux Kustomize generators?)
- Should this create reusable patterns for multiple services?
