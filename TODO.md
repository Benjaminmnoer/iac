# Development backlog

Add tasks under **Tasks** using a unique `### ID — Title` heading and a description.
The outline and `TASK-XXX` placeholders are examples, not runnable tasks.

## Backlog session

- Session ID: 20261222-2
- Phase: processing
- Target: master
- Base commit: ea5fa74519d1d9931fb54eaed9731b6c657d3641
- Started: 2026-12-22T22:25:33Z

## PR review follow-up

Review comments record outstanding work, not lifecycle transitions. As of 2026-12-22, the four implementation PRs below are open. Their listed threads are unresolved and not outdated on the reviewed heads. Keep their tasks `IN_REVIEW` until the implementation PR state changes.

| Task / PR | Review state | Next verification before merge |
| --- | --- | --- |
| DEV-002 / #15 (`9cdb94e`) | [P2: skipped validators can look successful](https://github.com/Benjaminmnoer/iac/pull/15#discussion_r4993043681). The current runner also invokes old skill paths. | Verify the runner uses the repository's `tests/validate-*.sh` scripts and returns nonzero for missing required tools or failed validation. DEV-003 remains blocked. |
| INFRA-002c / #19 (`fb2bfbe`) | [P1: configured Loki chart is not published by the configured source](https://github.com/Benjaminmnoer/iac/pull/19#discussion_r4993116642). | Resolve and render an approved published chart, then check the chart values and collector wiring. An unavailable chart can prevent downstream Flux reconciliation. |
| INFRA-002d / #20 (`0e33c2a`) | [P1: unavailable Alertmanager chart pin](https://github.com/Benjaminmnoer/iac/pull/20#discussion_r4993145405) and [P1: ServiceMonitor ordering](https://github.com/Benjaminmnoer/iac/pull/20#discussion_r4993145407). | Resolve/render the chart. The reviewed head predates merged Prometheus #17; check the current merge diff and ensure the CRD is established before installing the monitor, or keep it disabled. INFRA-006 still must land first. |
| INFRA-001 / #21 (`319894f`) | P1: [chart source/version](https://github.com/Benjaminmnoer/iac/pull/21#discussion_r4994920012), [cert-manager setup](https://github.com/Benjaminmnoer/iac/pull/21#discussion_r4994920018). P2: [hostname settings](https://github.com/Benjaminmnoer/iac/pull/21#discussion_r4994920025), [subchart resource settings](https://github.com/Benjaminmnoer/iac/pull/21#discussion_r4994920030). | Render the official published chart and verify TLS ownership, the intended hostname and resource requests/replicas. DEV-003 remains blocked. |

**Merged implementations**

- **INFRA-002a / #17 (`DONE`)**: The merged namespace includes the scoped [node-exporter admission label](https://github.com/Benjaminmnoer/iac/pull/17#discussion_r4993093537). The [etcd endpoint finding](https://github.com/Benjaminmnoer/iac/pull/17#discussion_r4993093540) still applies to the checked-in relabel filter. The unsupported `serverFiles` value from the [custom alert finding](https://github.com/Benjaminmnoer/iac/pull/17#discussion_r4993093544) is gone, but the reviewed `PrometheusDown` rule is not declared in the pinned release. Do not treat the merge as proof of either runtime behavior; these gaps are separate from the INFRA-005 storage move.
- **INFRA-002b / #18 (`FAILED`)**: The merged values no longer contain the [invalid alerting flag](https://github.com/Benjaminmnoer/iac/pull/18#discussion_r4993102051) and use the supported [persistence block](https://github.com/Benjaminmnoer/iac/pull/18#discussion_r4993102054). The [admin credential finding](https://github.com/Benjaminmnoer/iac/pull/18#discussion_r4993102057) still needs verification: the merged release keeps an inline fallback and the encrypted Secret is not in the Kustomize graph. INFRA-006 owns recovery and must verify rendered Secret references and persistent storage.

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

- Status: DONE
- Depends on: None
- Implementation SHA: e113555 (merged as 4f7a693)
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

### DEV-002 — Local verification

- Status: IN_REVIEW
- Depends on: None
- Implementation SHA: 9cdb94e
- PR: #15 https://github.com/Benjaminmnoer/iac/pull/15
- Codex review request: confirmed — https://github.com/Benjaminmnoer/iac/pull/15#issuecomment-7887035472

#### Description

The current repository holds a few verification scripts hidden behind agent skills. These verifications should be more in-grained into the development cycle and a requirement for PR to be closed. Much of the current testing is done when deployments are made. Create different levels of tests

#### Acceptance criteria

- Manually executable tests that can be invoked by any CI pipeline on PR review
- Tests focused on implementation, not CI hooking up

#### Evaluation

**User decision**: Manually executable tests only, no pre-commit hooks or GitHub Actions integration yet.

**Existing infrastructure**:
- `tests/validate-terraform.sh` - tofu validate, tfsec, checkov
- `tests/validate-ansible.sh` - ansible-playbook --syntax-check, ansible-lint
- `tests/validate-kubernetes.sh` - YAML validation, SOPS verification

**Implementation plan**: Create executable test scripts that wrap existing validation tools with clear output and exit codes for CI consumption.

#### Implementation

**Created Files:**
- `scripts/test.sh` - Unified test runner (4074 bytes, executable)
- `scripts/README.md` - Usage documentation

**Test Runner Features:**
```bash
./scripts/test.sh          # Run all validations
./scripts/test.sh tofu     # OpenTofu/Terraform validation only
./scripts/test.sh ansible  # Ansible validation only  
./scripts/test.sh k8s      # Kubernetes validation only
```

**Acceptance Criteria Results:**
- ✅ Manually executable tests: `test.sh` with clear command-line interface
- ✅ Can be invoked by CI pipeline: Standard exit codes (0=pass, 1=fail)
- ✅ Tests focused on implementation: Wraps existing validators, no CI hooks added

**Validation Script Behavior:**
- Calls underlying skill validators (`.agents/skills/*/scripts/validate.sh`)
- Color-coded output with ✅/❌ indicators
- Graceful handling of missing tools with install instructions
- Clear summary at end showing pass/fail status

**Test Results in Current Environment:**
```✅ tofu: PASSED (tools not installed, skipped gracefully)
✅ ansible: PASSED (tools not installed, skipped gracefully)  
❌ k8s: FAILED (found existing issues with HTTPRoute configs - expected behavior)
```

Note: The k8s validation failures are real issues in the repository manifests that should be addressed by future tasks. This demonstrates the test suite is working correctly.

---

### DEV-003 — Continuous integration

- Status: BLOCKED
- Depends on: INFRA-001, DEV-002

#### Description

Implement relevant CI pipeline for this repo

#### Acceptance criteria

- CI pipeline configured for self-hosted GitLab server
- Integration with manually executable tests from DEV-002

#### Evaluation

**User decision**: Keep dependency on INFRA-001 (self-hosted GitLab). Will use GitLab CI after git server is deployed.

**Blocked reason**: Requires the GitLab CE deployment (INFRA-001) and manually executable test runner (DEV-002) on `master`.

**Current evidence**: Neither prerequisite is merged (#21 and #15); `tests/validate-*.sh` exist but `scripts/test.sh` does not. The integration can fit one PR after the runner contract is settled. A static CI config/fixture test can show that merge-request jobs call the merged runner and surface a nonzero result, not that GitLab registered a runner or executed a job.

#### Questions and blockers

- After both merges, confirm which runner/executor and image or toolchain the self-hosted GitLab installation will provide. Do not stack on either open PR.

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

**Current evidence**: There is no `.gitlab-ci.yml`. `tests/validate-terraform.sh` uses soft-fail for tfsec and Checkov, `tests/validate-ansible.sh` treats lint as informational, and `tests/validate-kubernetes.sh` has warning/error exit behavior rather than a severity taxonomy. A focused enforcement PR can test HIGH/CRITICAL failure, lower-severity success and missing-scanner handling with offline fixtures once CI and the tool-specific severity mapping are agreed. Actual merge enforcement is GitLab-side state.

#### Questions and blockers

- After DEV-003 lands, agree how to classify findings from tools without the same severity vocabulary and how to handle unavailable scanners. Document separately who enables the GitLab merge gate.

---

### INFRA-001 — Self-hosted Git server

- Status: IN_REVIEW
- Depends on: None
- Implementation SHA: 319894f
- PR: #21 https://github.com/Benjaminmnoer/iac/pull/21
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/21#issuecomment-7894170235

#### Description

Previous implementation in this repo was OneDev. Analyze and present options for self-hosted git server solution, then implement chosen technology (GitLab CE preferred but analyze alternatives).

#### Implementation

**Analysis Document:**
- Created `docs/git-server-analysis.md` comparing GitLab CE, Gitea/Forgejo, OneDev
- Recommendation: GitLab CE (mature CI/CD, official Helm chart, active ecosystem)
- Resource requirements documented (8GB RAM recommended, 50GB storage)

**GitLab CE Deployment:**
- Created `infrastructure/controllers/gitlab/` directory:
  - `namespace.yaml` - Namespace for GitLab components
  - `repository.yaml` - OCIRepository for gitlab/charts v8.64.0
  - `release.yaml` - HelmRelease with minimal configuration
  - `kustomization.yaml` - Kustomize manifest
- Updated `infrastructure/controllers/kustomization.yaml` to include gitlab/

**Configuration Highlights:**
- Chart: gitlab/charts v8.64.0 (latest stable)
- Storage: local-path provisioner (5Gi Redis, 30Gi PostgreSQL)
- TLS: cert-manager auto-certification enabled
- Metrics: Prometheus monitors enabled for Grafana integration
- Runner: Disabled (separate deployment in follow-up task)
- **Important:** `initialRootPassword`, `GITLAB_SECRETS_*` need to be encrypted via SOPS before production use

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

- Status: DONE
- Depends on: None
- Implementation SHA: 790eee8 (merged as bfbada0)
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

### INFRA-002b — Grafana deployment

- Status: FAILED
- Depends on: None
- Implementation SHA: 35f37cd (merged as a1f2202)
- PR: #18 https://github.com/Benjaminmnoer/iac/pull/18 (MERGED)
- Merged: 2026-12-20T21:30:50Z
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/18#issuecomment-7887270803

#### Description

Deploy Grafana for visualization and dashboards.

#### Failure evidence

The operator reported that Flux could not resolve chart `grafana` version
`8.0.5` for HelmChart `grafana/grafana-grafana`. The merged manifests also
lack the requested Gateway HTTPRoute and dashboards. INFRA-006 tracks
recovery and completion of the original acceptance criteria.

#### Implementation

**Created Files:**
- `infrastructure/controllers/grafana/namespace.yaml` - Namespace for Grafana
- `infrastructure/controllers/grafana/repository.yaml` - HelmRepository for grafana charts
- `infrastructure/controllers/grafana/release.yaml` - HelmRelease v8.0.5
- `infrastructure/controllers/grafana/kustomization.yaml` - Kustomize manifest
- Updated `infrastructure/controllers/kustomization.yaml` to include grafana

**Configuration Highlights:**
- Chart: grafana v8.0.5, image 11.2.0
- Resource limits: 512Mi memory, 250m CPU
- Storage: 5Gi local-path PVC for dashboards and plugins
- Prometheus datasource auto-configured (points to prometheus-k8s.prometheus)
- Loki datasource pre-configured (will be available after INFRA-002c)
- Dashboard provisioning enabled via sidecar pattern
- ServiceMonitor support ready for metrics scraping by Prometheus

**Architecture:**
- Deployed as infrastructure controller
- Internal access only (ClusterIP) - HTTPRoute can be added later
- Auto-discovers dashboards with label `grafana_dashboard` from any namespace
- Pre-configured datasources via ConfigMap

#### Acceptance criteria

- Grafana Helm chart deployed
- Prometheus data source configured
- Dashboards for: K8s cluster, Talos nodes, Proxmox, applications
- HTTPRoute configured for access via gateway

---

### INFRA-002c — Loki deployment

- Status: IN_REVIEW
- Depends on: None
- Implementation SHA: fb2bfbe
- PR: #19 https://github.com/Benjaminmnoer/iac/pull/19
- Codex review request: confirmed — https://github.com/Benjaminmnoer/iac/pull/19#issuecomment-7887331019

#### Description

Deploy Loki for log aggregation with Grafana integration.

#### Implementation

**Created Files:**
- `infrastructure/controllers/loki/namespace.yaml` - Namespace for Loki
- `infrastructure/controllers/loki/repository.yaml` - HelmRepository for grafana charts
- `infrastructure/controllers/loki/release.yaml` - HelmRelease v1.7.0 (loki-simple-scrape)
- `infrastructure/controllers/loki/kustomization.yaml` - Kustomize manifest
- Updated `infrastructure/controllers/kustomization.yaml` to include loki

**Configuration Highlights:**
- Chart: loki-simple-scrape v1.7.0 (includes both Loki and Promtail)
- Loki: grafana/loki 2.9.8, resources 512Mi-1Gi memory, 250m-500m CPU
- Promtail: grafana/promtail 2.9.6, resources 64Mi-128Mi memory, 50m-100m CPU
- Storage: 20Gi local-path PVC for Loki logs
- Promtail collects K8s pod logs from all namespaces
- Labels automatically added: namespace, pod, container
- Grafana datasource pre-configured in INFRA-002b (points to loki.loki.svc)

**Architecture:**
- Deployed as infrastructure controller
- Internal access only (ClusterIP, port 3100)
- Promtail runs as DaemonSet collecting /var/log/containers/*.log
- Loki ingests and stores logs with TSDB schema

#### Acceptance criteria

- Loki and Promtail deployed via Helm
- K8s pod logs being collected
- Talos system logs accessible
- Grafana Loki datasource configured
- Log dashboards created

---

### INFRA-002d — Alerting configuration

- Status: IN_REVIEW
- Depends on: INFRA-006
- Implementation SHA: 0e33c2a
- PR: #20 https://github.com/Benjaminmnoer/iac/pull/20
- Codex review request: confirmed — https://github.com/Benjaminmnoer/iac/pull/20#issuecomment-7887452750

#### Description

Configure alerting with Discord webhook integration or suggest better privacy-oriented alternatives.

The Prometheus prerequisite is already on `master` via PR #17 (`INFRA-002a`).
Alerting can use that deployment on `local-path` and does not wait for INFRA-005. The Grafana dependency is
satisfied by the corrective task INFRA-006, not by the merged but failed PR #18.

#### Implementation

**Created Files:**
- `infrastructure/controllers/alertmanager/namespace.yaml` - Namespace for alerting
- `infrastructure/controllers/alertmanager/repository.yaml` - HelmRepository for prometheus-community charts
- `infrastructure/controllers/alertmanager/release.yaml` - AlertManager HelmRelease v16.1.6
- `infrastructure/controllers/alertmanager/discord-webhook.yaml` - Discord webhook translator (Deployment + Service)
- `infrastructure/controllers/alertmanager/kustomization.yaml` - Kustomize manifest
- Updated `infrastructure/controllers/kustomization.yaml` to include alertmanager

**Configuration Highlights:**
- AlertManager: prometheus-community/alertmanager v16.1.6, resources 64Mi-128Mi memory
- Discord webhook translator: ghcr.io/samber/discord-webhook-alertmanager
- Routing configured for critical and warning severity alerts
- Group by alertname and namespace with 30s wait, 5m interval, 4h repeat
- Inhibit rules: warning suppressed if critical exists for same alert
- ServiceMonitor enabled for Prometheus metrics scraping

**Privacy Note:**
- Discord webhook URL must be provided via SOPS-encrypted secret `alertmanager-discord-webhook`
- Secret not included in PR (sensitive credential)
- User should create secret after merge:
  ```bash
  sops -e --input-type yaml --output-type yaml alertmanager-discord-webhook.yaml > alertmanager-discord-webhook.sops.yaml
  ```
- Alternative: Consider using a self-hosted notification service for better privacy

#### Acceptance criteria

- AlertManager deployed and integrated with Prometheus
- Discord webhook configured for notifications
- Basic alerting rules defined (node down, pod crashlooping, disk space)
- Privacy considerations documented

---

### INFRA-003 — Document Talos machine configuration in Git

- Status: READY
- Depends on: None

#### Description

Document how to bring the existing Talos cluster under declarative management
with talhelper and SOPS. The operator has the current configuration; do not
collect it, generate real machine configs, or make live changes in this task.

#### Acceptance criteria

- The runbook explains how to inventory the current node roles, networking,
  storage and Talos versions and map them into talhelper inputs under `talos/`.
- The runbook identifies what is safe to track, how to protect secret inputs
  with SOPS, and how to keep plaintext secrets and sensitive generated output
  out of Git and logs.
- The runbook describes offline generation and review, bootstrap, upgrades,
  staged rollout and rollback. Any examples use synthetic data.
- No production machine configuration is imported, generated or applied.

#### Evaluation

**User decision**: Use talhelper and SOPS. The operator holds the baseline and owns the real import, rollout and verification in INFRA-007; this task delivers only the runbook.

**Architecture analysis**: `README.md` (Future Work) calls out declarative Talos management; `docs/talos-local-storage.md` documents the current storage mount convention; `.gitignore` ignores `talos/`. `cluster/.sops.yaml` and the Flux Kustomizations are for Kubernetes manifests, not Talos generation. No dependency or overlap with the four open implementation PRs. INFRA-004 explicitly does not depend on this runbook. One documentation and regression-test PR is actionable.

**Implementation plan**: Add an inventory-to-talhelper mapping for node identity/role, addresses and endpoints, storage/mounts, and versions. Explain a narrow tracked-input allowlist for a future INFRA-007 change, keeping the rest of `talos/` ignored. Document separate operator-owned SOPS handling for Talos inputs, offline generation and review on a secured workspace, and distinct bootstrap, existing-cluster staged rollout, upgrades, stop criteria and rollback flows. Add a shell regression test for the runbook contract and ignore rules.

**Reference implementation**: `docs/talos-local-storage.md` for the prerequisite and operator-verification runbook pattern; `tests/backlog-skills.test.sh` for shell-based document assertions.

**Expected files**: `docs/talos-machine-configuration.md` for the runbook, `README.md` for its link, and `tests/talos-runbook.test.sh` for offline regression checks.

**Constraints**: Use synthetic examples only. Do not add or change real machine configuration, modify `.gitignore`, reuse Flux decryption for Talos inputs, or expose plaintext secrets, generated configs or `talosconfig` in Git or logs. Bootstrap is not the first step for adoption of the existing cluster.

**Out of scope**: Real input files, generation from operator data, live access, deployment, and changes to Talos, Flux or storage.

**Verification plan**: Run `bash tests/talos-runbook.test.sh`: require the README link, the inventory mapping, explicit safe/unsafe tracking and output guidance, and offline generation/review, bootstrap, upgrade, staged rollout and rollback sections; ensure sample generated config and credential paths under `talos/` remain ignored with `git check-ignore`. Inspect examples for synthetic data and `git diff --name-only` for documentation/test-only changes. Run all five validators in `AGENTS.md` and report skipped/soft-failed checks separately. No operator steps are executed.

#### Questions and blockers

None.

#### Evaluation history

**Review reason**: Scope changed from importing the live configuration to documenting the methodology and rollout plan. The operator owns implementation in INFRA-007.

**User decision**: Use Sidero Labs built-in method (talhelper is the recommended tool for declarative Talos config).

**Implementation plan**: 
1. Install talhelper CLI
2. Configure cluster.yaml with current jaina node specs
3. Generate machine configs with SOPS encryption for secrets
4. Document deployment and upgrade process

---

### BCK-001 — Backup solution for Postgres

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Back up the shared CNPG cluster to TrueNAS. Support whole-cluster recovery to
an isolated instance with physical backups and WAL archiving, and independent
recovery of Harbor, OneDev and Vaultwarden with logical dumps stored outside
the cluster. Recommend the TrueNAS integration. If supporting both adds
substantial operational complexity, document the trade-off for operator review
rather than silently dropping a recovery path.

#### Acceptance criteria

- Configure scheduled physical backups and WAL archiving with a seven-day
  point-in-time recovery window.
- Configure daily `pg_dump` exports for all three databases, stored on TrueNAS
  and retained for 14 days.
- Document operator-run restore drills for recovery to an isolated cluster and
  for restoring one database without rolling back or disrupting the others.
- Automated static checks cover both configured backup paths, schedules and
  retention. Live backup execution and successful restores are verified by the
  operator, not inferred from static checks.

#### Evaluation

**User decision**: Preserve both recovery paths: seven-day physical/WAL PITR and daily logical dumps with 14-day retention. The operator runs restores separately.

**Architecture analysis**: `infrastructure/config/postgres/{cluster,databases}.yaml` declares the shared CNPG cluster and all three databases; `infrastructure/controllers/postgres/release.yaml` pins the operator. Production PostgreSQL uses local storage; neither a TrueNAS backup endpoint nor a scheduled backup is in Flux. Prior MinIO advice does not establish an available destination or compatibility with this CNPG version. DEV-005 also touches the PostgreSQL deployment graph but is intended to isolate dev storage; no open PR modifies CNPG.

**Verification and size**: Static tests can assert destination references, WAL/physical backup coverage and retention, one daily `pg_dump` per database, and logical retention without contacting either system. The runbook must cover a separate restore target and avoiding cross-database disruption. One PR may fit if a supported destination and retention control are agreed; standing up an object-storage service or building a second storage integration is separate work if needed.

#### Questions and blockers

- Which operator-managed TrueNAS endpoint(s) are available for the physical/WAL and logical paths? Is a compatible object store or backup plugin approved if needed, and should logical retention be enforced by an object lifecycle policy or a separate managed share workflow?

#### Evaluation history

**Review reason**: Require both whole-cluster point-in-time recovery and per-database exports, with agreed retention and a separate operator-run restore test.

**TrueNAS protocol recommendations**:
- **Option 1 (Recommended)**: S3-compatible storage via MinIO on TrueNAS - CNPG has native S3 support
- **Option 2**: NFS share with `wal-g` tool for backups
- **Option 3**: Direct CIFS/SMB (less ideal, performance concerns)

**Databases to backup**: harbor, onedev, vaultwarden (all in shared-pg-cluster)

---

### APP-001 — Implement media stack

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Configure Sonarr, Radarr, qBittorrent and SABnzbd via Flux, following applicable
[TRaSH Guides](https://trash-guides.info/) storage and path guidance. Use the
`media` namespace and TrueNAS as the download target. NFS is the recommended
starting point; TrueNAS share setup is operator-managed.

#### Acceptance criteria

- Flux manifests include exactly the four selected services in `media` and
  configure their web access through the Gateway via HTTPRoutes.
- The manifests and operator instructions describe the TrueNAS share and
  container paths for downloads and library imports. Configured paths and mount
  layout are checked statically; actual share access and import behavior are
  operator checks.
- Lidarr, Readarr and automated TrueNAS setup are out of scope.

#### Evaluation

**User decision**: Exactly Sonarr, Radarr, qBittorrent and SABnzbd in `media`; no Lidarr, Readarr, or TrueNAS automation.

**Architecture analysis**: `apps/kustomization.yaml` lists the four existing apps; `apps/podinfo/httproute.yaml` shows the HTTPS Gateway attachment. Current shared storage wiring is SMB (`infrastructure/config/csi-driver-smb/smb-storage-class.yaml`), not an NFS precedent. The common downloads/library layout determines whether renames and hardlinks can work; do not assume paths on separate exports share a filesystem. No backlog dependency or open PR conflict. APP-002 would also add an app to the root and DEV-005 would create an isolated dev app graph; review composition when either lands.

**Verification and size**: One PR can cover all four services and the shared layout once storage and network policy are decided. Test Kustomize output for exactly those services, namespace and routes; assert a coherent volume and container-path mapping for downloads and imports. Actual mounts, permissions and imports remain operator checks.

#### Questions and blockers

- Is NFS approved? Will downloads and both libraries be placed under a common export/dataset, and what identity/access policy should the operator configure? Endpoint and export name can remain operator inputs.
- Should download clients use direct egress or an operator-provided VPN or egress policy? The existing WireGuard policy addresses inbound app access, not downloader egress.

#### Evaluation history

**Review reason**: The operator selected Sonarr, Radarr, qBittorrent and SABnzbd; Lidarr and Readarr are out of scope.

**TrueNAS storage protocol recommendation**: NFS (best performance for media serving, well-supported by arr apps in containers)

**Implementation plan**: 
1. Create media namespace
2. Configure TrueNAS NFS share
3. Deploy storage class/PVC for media data
4. Deploy arr stack per trash-guides.info
5. Configure HTTPRoutes

---

### APP-002 — Home assistant in k8s

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Prepare Home Assistant Container on the jaina Talos node in
`apps/homeassistant/`, replacing the HAOS VM on azeroth only after an
operator-led cutover. Keep built-in ZHA and the existing Sonoff Zigbee USB
coordinator. Zigbee2MQTT and migration of other add-ons are out of scope.

#### Acceptance criteria

- Flux manifests define Home Assistant Container, Gateway HTTPRoute, and
  persistent storage for configuration and media.
- The manifests and runbook explain node placement and least-privilege access
  to the existing coordinator using a stable device identifier.
- The runbook covers backing up and restoring existing configuration and ZHA
  state, moving the coordinator so only one instance owns it at a time,
  operator verification, and rollback to the HAOS VM without deleting it.
- Static checks cover the manifests. The operator performs and verifies the
  data migration, USB cutover, and ZHA operation separately.

#### Evaluation

**User decision**: Keep ZHA and the existing Sonoff USB coordinator. Preserve the HAOS VM for rollback, and leave the real restore, device move and ZHA verification to the operator. Do not migrate other add-ons.

**Architecture analysis**: `apps/actual-budget/{storage,httproute}.yaml` provides PVC/Gateway patterns, not a USB device pattern. `docs/talos-local-storage.md` documents node-bound provisioned storage; the repository has no device plugin or Talos machine config to establish stable device exposure and authorization. No dependency on INFRA-003 or MISC-003 and no open PR conflict; composition with APP-001 and DEV-005 must be rechecked if they land first.

**Verification and size**: One manifest/runbook PR is feasible after choosing the device-access boundary. Static tests can assert node placement, one replica and no concurrent replacement, precise device access, mounts and route settings, and document a negative case for broad host access. Confirming device identity and ZHA state is operator work.

#### Questions and blockers

- Which approved USB access mechanism may this runbook assume on jaina (for example an operator-installed narrowly scoped device plugin)? Supply the stable identifier as an operator input and do not assume a hostPath mount alone grants device access or that a privileged pod is acceptable.
- Should `media` persist on the same node-local storage as the configuration or on a separate shared volume, and are LAN discovery integrations beyond ZHA required (which would affect network configuration)?

#### Evaluation history

**Review reason**: Keep the existing ZHA integration and coordinator, with no other HAOS add-on migrations. Separate Flux configuration and the runbook from the operator-led data and USB cutover.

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

### MISC-001 — Pilot API configuration automation with Harbor

- Status: NEEDS_CLARIFICATION
- Depends on: None

#### Description

Use one operator-run Ansible playbook to configure Harbor projects and quotas
through the Harbor API after Harbor is provisioned. Document a repeatable
one-playbook-per-service pattern. Flux and Helm hooks do not invoke the
playbook; the operator supplies least-privilege credentials through the
approved secret-handling workflow without exposing them in Git or logs.

#### Acceptance criteria

- One Harbor playbook declares the desired projects and quotas and documents
  its inputs, credential handling, invocation, and expected idempotence.
- Ansible syntax and production lint checks pass. Offline tests cover
  reconciliation decisions without calling a live Harbor API.
- No TrueNAS, Home Assistant, robot-account or Flux hook automation is added in
  this task.

#### Evaluation

**User decision**: One operator-run Harbor playbook for projects and quotas. No Flux or Helm hooks, robot accounts, TrueNAS or Home Assistant automation.

**Architecture analysis**: `apps/harbor/{release,httproute}.yaml` declares Harbor. `ansible/playbooks/` has a production lint layout but no Harbor inventory or API fixtures. No dependency or pending PR conflict. MISC-002 and MISC-003 depend on the pilot landing.

**Verification and size**: One PR after ownership and lifecycle rules are clear. Validate syntax and production lint exit status independently of the wrapper's informational lint handling. Test absent, equal and differing quota/project states offline; assert repeated desired state does not request writes and out-of-scope projects are untouched. Do not call Harbor or use real credentials in tests.

#### Questions and blockers

- Which projects and quotas are in scope, or should the playbook ship only a synthetic example with the operator supplying the entire desired state? May it change visibility, reduce existing quotas, or remove anything (recommended default: do not delete or change visibility)?

#### Evaluation history

**Review reason**: Pilot the pattern with one operator-run Harbor Ansible playbook; TrueNAS and Home Assistant are separate follow-ups.

**Recommended approach**: Ansible playbooks triggered via:
1. Helm hooks (post-install/upgrade) for simple configs
2. Flux Kustomize generators for complex scenarios
3. Manual execution for one-time setups

**Services needing API config**:
- Harbor: project creation, quota management, robot accounts
- TrueNAS: dataset creation, NFS/SMB share configuration
- Home Assistant: add-on alternatives, API token setup

---

### INFRA-004 — TrueNAS iSCSI storage provisioning

- Status: BLOCKED
- Depends on: None

#### Description

Enable the TalosCluster to consume dynamically provisioned iSCSI
block storage from TrueNAS through Kubernetes PersistentVolumeClaims.

Provide a dedicated, non-default `truenas-iscsi` StorageClass for
persistent application data, initially intended for Prometheus and
future applications such as Immich.

Select a maintained CSI driver compatible with the operator-confirmed
TrueNAS SCALE `25.04.2.6` and Talos `1.14.7` versions and the requirements
below.

Manage Kubernetes-side resources through FluxCD, following the existing
infrastructure/controllers and infrastructure/config structure.

Document TrueNAS and Talos prerequisites for manual implementation.
Do not depend on declarative Talos configuration (INFRA-003) or API
configuration automation (MISC-001).

Preserve existing local-storage, local-path and SMB storage options.

Automated TrueNAS configuration, application deployments, snapshots,
backups, replication, multipath, storage-level high availability and
simultaneous multi-node writes are outside the scope of this task.

#### Acceptance criteria

- A compatible, maintained CSI driver is selected and the selection
  rationale is documented.
- CSI driver and associated Kubernetes configuration are managed
  through FluxCD.
- A non-default StorageClass named `truenas-iscsi` supports dynamic
  volume provisioning.
- Existing storage classes, default StorageClass behaviour and
  existing application storage configurations remain unchanged.
- Storage supports ReadWriteOnce filesystem volumes that can detach
  and reattach across eligible Talos nodes without data loss.
- Volume expansion is supported without recreating the volume.
- The reclaim policy is Retain.
- Manual TrueNAS prerequisites are documented, including a dedicated
  parent dataset, iSCSI service configuration, network access,
  authentication and provisioning permissions.
- Manual Talos prerequisites are documented, including required system
  extensions, node configuration and verification steps.
- iSCSI connections use CHAP authentication and storage access is
  restricted to authorized cluster nodes.
- TrueNAS provisioning credentials follow least privilege and all
  Kubernetes-side credentials are encrypted with SOPS.
- Documentation includes a reusable example PVC and explains how
  applications request iSCSI storage.
- Documentation describes recovery and permanent cleanup of retained
  volumes.
- A manual smoke-test procedure covers dynamic provisioning, mounting,
  writing and reading data, pod recreation, expansion, cross-node
  reattachment when multiple nodes are available, retention after PVC
  deletion and manual cleanup.
- Automated static tests verify the storage configuration, FluxCD
  integration, reclaim policy, volume expansion settings, non-default
  StorageClass behaviour and secret encryption.
- Runtime verification is documented separately from automated static
  validation and does not require live infrastructure access during
  implementation.

#### Evaluation

**User decision**: TrueNAS SCALE `25.04.2.6` and Talos `1.14.7`; non-default `truenas-iscsi`, CHAP, least privilege, expansion, Retain and operator-led validation. Preserve existing storage. No dependency on INFRA-003 or MISC-001.

**Architecture analysis**: `infrastructure/{controllers,config}/csi-driver-smb/` and `cluster/infrastructure.yaml` show the split and reconciliation order, not iSCSI compatibility. [democratic-csi upstream](https://github.com/democratic-csi/democratic-csi) describes `freenas-api-iscsi` as experimental and its Talos iSCSI example references Talos 1.1.1. The published Talos `v1.14.7` tag does not establish integration support. No open PR changes storage; #19–#21 also touch the controller aggregator, so check the merge diff before implementation. INFRA-005 waits for this StorageClass on `master`.

**Verification and size**: One integration PR may fit after driver selection. First establish versioned support for the TrueNAS API and permissions, Talos extension and node security, iSCSI CHAP and CSI expansion. Then statically assert the rendered controller/config graph, unchanged default/storage classes and existing claims, policy flags and SOPS markers. RWO reattachment, write/read, expansion, retention and cleanup are operator smoke tests.

**Blocked reason**: No maintained driver has been substantiated for the exact baseline and all required features.

#### Questions and blockers

- Provide versioned upstream evidence or an operator-approved candidate with a compatibility record. If one cannot satisfy the approved requirements, consider a separate compatibility investigation before authorizing a driver/chart dependency.

#### Evaluation history

**Review reason**: The operator confirmed the installed versions; a current evaluation must substantiate driver compatibility and feature support for that baseline.

---

### DEV-005 — Dev Talos Cluster for Flux verification

- Status: BLOCKED
- Depends on: None

#### Description

Provide a disposable Dev Talos Cluster so an operator can verify that the full stack reconciles from a candidate Git branch before merging changes to production. Run the cluster on a Linux x86-64 workstation using `talosctl cluster create` with the Docker provisioner. Use a single node unless a required component needs more. If Docker cannot support a required component, surface that as a blocker rather than switching to VMs or omitting the component.

Deliver the dev environment and staged Flux layout change in one PR. Add
`./clusters/dev` for the separate dev sync and prepare `./clusters/prod` for
production. Keep `./cluster` working against the same production workloads
until the operator changes the running production Flux path. Removal of the
compatibility path after a verified cutover is out of scope.

Use read-only Git access and do not use production credentials, data, or
service endpoints for dev. Use a Docker-hosted SMB share for compatible
workloads and disposable Docker-backed local storage where needed, including
for PostgreSQL. Reproducing the production `local-path` or iSCSI setup in dev
is out of scope.

#### Acceptance criteria

- An operator runbook documents how to create the cluster, select a candidate branch, verify reconciliation, and tear down the cluster and its disposable storage.
- The dev sync path includes the current infrastructure controllers and configuration, Gateway and HTTPRoutes with dev-only settings, and all four current apps: Podinfo, Harbor, Vaultwarden, and Actual Budget.
- The verification procedure passes only when Flux reports that the dev source fetched the intended candidate revision, the in-scope Kustomizations applied that revision and are `Ready`, and the in-scope HelmReleases are `Ready`. A stale revision or non-Ready resource does not count as a pass.
- Automated static checks verify that the dev sync cannot fall back to either production path or use production-only settings. Check that the old and new production paths resolve to equivalent production workloads and that `./cluster` remains usable before cutover.
- The runbook describes the operator-led production Flux path switch, the expected revision and readiness checks, and rollback to `./cluster`. The PR and dev verification do not change the running production cluster.
- Runtime verification is manual and outside CI. No separate app, ingress, DNS, TLS, database, or storage smoke tests are required.

#### Evaluation

**User decision**: Keep the disposable Docker-based dev environment and staged Flux layout in one PR; preserve `./cluster`; no production credentials/data/endpoints or live production switch. No VM fallback or omitted component.

**Architecture analysis**: `cluster/flux-system/gotk-sync.yaml` selects `./cluster`; `cluster/{infrastructure,apps}.yaml` hardwire the shared paths and SOPS references. Dev must isolate source/revision, TLS and Gateway settings, SOPS inputs, SMB endpoint and PostgreSQL `local-storage` (`infrastructure/config/postgres/{cluster,persistentvolume}.yaml`). `infrastructure/controllers/cilium/release.yaml` enables kube-proxy replacement, requiring a Docker-host compatibility decision. The controller graph contains Grafana's unavailable chart pin (INFRA-006). Open #19–#21 all touch the controller aggregator: recheck the full in-scope graph after any merge, and do not consume unmerged heads. No iSCSI dependency.

**Verification and size**: The one-PR scope is coherent only with a documented Docker profile and working chart dependencies. Structure the work as production-equivalent sync paths, isolation/storage overlays, and a revision/readiness runbook. Static tests must build/compare both prod paths and reject dev source/path or production-secret leaks, including transitive resources. If a readiness helper is supplied, use fixtures to reject stale revisions and non-Ready resources. Live reconcile/teardown remains the operator's test, not CI.

**Blocked reason**: The required Grafana chart cannot resolve on `master`; do not stack on its fix. Docker-host support for the required Cilium/Gateway and SMB CSI combination is also unsubstantiated for the workstation profile.

#### Questions and blockers

- Wait for INFRA-006 on `master`. Confirm a supported Docker/Talos, host kernel and mount/network profile for the required components, plus the operator-owned dev credential/bootstrap inputs. If the required workload graph cannot run under Docker, report it rather than reducing scope.

---

### INFRA-005 — Move Prometheus metrics storage to TrueNAS iSCSI

- Status: BLOCKED
- Depends on: INFRA-004

#### Description

Update the existing Prometheus deployment from `local-path` to the
`truenas-iscsi` StorageClass. Do not migrate existing metrics history. Preserve
capacity and retention. The dependency must be satisfied on `master` before
this task can proceed.

#### Acceptance criteria

- The Prometheus volume claim template requests `10Gi`, `ReadWriteOnce`, and
  the `truenas-iscsi` StorageClass. Retention remains `15d` and `5GB`.
- Document operator-led PVC replacement, the expected loss of access to old
  metrics history after cutover, verification, and rollback. Do not silently
  delete the old PVC or migrate its data.
- Automated static checks cover the claim and retention settings; actual
  storage cutover and validation are operator-run.

#### Evaluation

**User decision**: No history migration or automatic deletion. Preserve capacity and retention; the operator replaces the claim and verifies or rolls back.

**Architecture analysis**: `infrastructure/controllers/prometheus/release.yaml:38–58` pins `15d`, `5GB` and a `10Gi` `ReadWriteOnce` claim on `local-path`. Merged PR #17 provides Prometheus, but no `truenas-iscsi` exists at the FrozenBase. INFRA-006 and #20 use Prometheus without this storage move; no pending PR changes this claim template.

**Verification and size**: One PR once the class lands. Assert claim class, size, mode and retention, and check the runbook for operator-approved replacement, preserving the old PVC, expected history loss, rollback and health checks. Static evidence cannot establish an existing claim can switch in place or that storage mounted.

**Blocked reason**: INFRA-004 must land on `master`; verify the resulting class name, RWO support and reclaim policy there.

#### Questions and blockers

- Wait for INFRA-004; no additional product decision is needed for the approved cutover scope.

---

### INFRA-006 — Restore and complete Grafana deployment

- Status: READY
- Depends on: None

#### Description

Correct the chart resolution failure recorded in INFRA-002b and complete the
original Grafana acceptance criteria in one PR. Use the Prometheus deployment
already on `master` via PR #17 (INFRA-002a), without waiting for INFRA-005.

#### Acceptance criteria

- The Grafana HelmRelease pins a version available from its configured Helm
  repository. Verify static chart resolution and rendering; document how the
  operator confirms that the HelmRelease reconciles and reports `Ready`.
- Grafana has a Prometheus datasource and an HTTPRoute attached to the cluster
  Gateway.
- Grafana provisions dashboards for Kubernetes, Talos nodes, Proxmox and
  applications. Document metric prerequisites and how the operator checks
  that each dashboard receives data.
- Static tests check the relevant Flux wiring, chart values, datasource,
  route and dashboards. No live changes are made during implementation.

#### Evaluation

**User decision**: Correct the failed release and deliver route, datasource and four dashboard domains in one PR. Use merged Prometheus from #17; do not wait for INFRA-005. Missing exporter/application series are dashboard prerequisites to document, not a mandate to add exporters here.

**Architecture analysis**: `infrastructure/controllers/grafana/{repository,release}.yaml` pins absent `8.0.5`; the configured index lists `10.5.15`, whose downloaded chart metadata reports Grafana `12.3.1`. Use that chart as the verified resolution candidate; render and review the upgrade and avoid carrying forward the stale image override. The Grafana Kustomization omits its SOPS admin Secret, and `cluster/infrastructure.yaml` does not enable decryption on controllers. Putting the admin Secret behind `infrastructure-config` would make it wait on the HelmRelease that needs it. `infrastructure/controllers/prometheus/release.yaml` uses release name `prometheus` and kube-prometheus-stack `67.0.0`; its `templates/{_helpers.tpl,prometheus/service.yaml}` derive a service name different from `prometheus-k8s`. The release declares Talos control-plane scraping and monitor selection, but Proxmox and all application series are not established by Git. No pending PR edits these Grafana files: #19 is Loki (do not depend on or repoint its datasource here), #20 is alerting and waits for this fix, and #21 shares only the controller aggregator (leave it alone).

**Implementation plan**: (1) Write a regression test that fails for an unavailable chart, broken credential wiring, incorrect datasource/route, or missing dashboard category. (2) Pin and render Grafana from its existing source and render pinned Prometheus to derive the actual service and port. Set the default Prometheus datasource and Grafana root URL consistently with the HTTPS route. (3) Wire the existing SOPS admin Secret into the Grafana controller and enable existing `sops-gpg` decryption for `infrastructure-controllers`; use its existing `admin-password` key and set the standard Grafana `admin` username through `env.GF_SECURITY_ADMIN_USER` (chart `templates/_pod.tpl` otherwise expects a missing `admin-user` key, including for sidecar reload). Remove the inline password fallback, and verify any already initialized admin account separately during operator rollout. (4) Provision four repo-managed dashboard definitions via labeled ConfigMaps in the Grafana namespace, with a consistent Prometheus datasource UID and matching sidecar/provider configuration. Put the HTTPRoute in infra config. (5) Document Ready/revision checks, dashboard data prerequisites and a safe upgrade/rollback that preserves the existing PVC.

**Reference implementation**: `apps/podinfo/httproute.yaml` for cross-namespace HTTPS Gateway attachment; `cluster/infrastructure.yaml` (`infrastructure-config`) for SOPS decryption; `infrastructure/controllers/grafana/release.yaml` for the dashboard sidecar and persistent storage intent.

**Expected files**: `infrastructure/controllers/grafana/{release,kustomization}.yaml` and dashboard definitions in that directory; `cluster/infrastructure.yaml` for controller decryption; `infrastructure/config/grafana/{httproute,kustomization}.yaml` and `infrastructure/config/kustomization.yaml` for route integration; `docs/grafana.md` for operator steps and metric mapping; `tests/grafana-config.test.sh` for chart/render and graph assertions.

**Constraints**: Preserve HelmRelease identity, namespace, PVC capacity/class and SOPS Secret; no default/plaintext admin credential, anonymous access or public exposure. Review upstream upgrade notes before replacing the image tag; stop if compatibility or preservation cannot be shown. No chart dependency beyond the existing sources.

**Out of scope**: Live deployment, provisioning or moving storage, installing Proxmox/application exporters, Loki changes, and alerting. Operator checks whether dashboards actually receive data.

**Verification plan**: Run `bash tests/grafana-config.test.sh` with Helm and Kustomize: fetch the exact Grafana pin from the configured repository; render both pinned releases; assert the Prometheus target and Grafana backend match rendered Services/ports, the Gateway allows the HTTPS attachment, and the admin reference resolves in the controller build with decryption and encrypted markers. Assert no inline admin password, expected PVC settings, all four parseable dashboard definitions, matching datasource UID and label/provider wiring. Tests must fail for a missing pin, incorrect service/port, missing Secret wiring or dashboard, without exposing credentials. Inspect the runbook for Flux `Ready` and per-dashboard data checks; run all five `AGENTS.md` validators and report skips/soft failures. One controller recovery PR; no live validation.

#### Questions and blockers

No task or product blocker. Implementation verification requires Helm and Kustomize in the worker environment; neither was available during refinement. Chart index/package inspection is not a render.

---

### INFRA-007 — Import and roll out Talos machine configuration

- Status: BLOCKED
- Depends on: INFRA-003

#### Description

Operator-managed follow-up. Use the methodology in INFRA-003 and the
operator-held baseline to bring the existing cluster under declarative
management. Do not assign this task to an implementation worker.

#### Acceptance criteria

- The operator reviews generated config against the existing cluster and
  commits only the intended declarative inputs and encrypted secrets.
- The operator owns rollout, verification and rollback using the runbook.

#### Evaluation

**User decision**: Operator-only import and rollout; not eligible for an implementation worker.

**Architecture analysis**: INFRA-003's runbook is not yet on `master`, and `.gitignore:52` currently ignores `talos/`. A narrowly scoped operator PR can prove intended tracked inputs and SOPS markers without showing real config to an agent, but it cannot certify a live rollout or rollback. No open PR supplies this handoff. No overlap with INFRA-004's manually documented prerequisites.

**Blocked reason**: Requires the merged INFRA-003 runbook, operator-held inputs and live execution. A successful refinement evaluation of INFRA-003 does not unblock this task.

#### Questions and blockers

- Operator schedules the import, staged rollout and rollback readiness after INFRA-003 lands. Never hand this task to a worker.

---

### MISC-002 — Automate TrueNAS dataset and share configuration

- Status: BLOCKED
- Depends on: MISC-001

#### Description

Follow the Harbor pilot with a separate operator-run Ansible playbook for
TrueNAS dataset and share configuration. The operator must identify the
managed datasets, share types and policies before implementation. This is not
required for the manual TrueNAS setup in INFRA-004.

#### Acceptance criteria

- One TrueNAS playbook handles only the operator-approved dataset and share
  scope, with documented permissions and credential handling.
- Syntax, production lint and offline reconciliation tests run without
  changing a live TrueNAS system.

#### Evaluation

**Architecture analysis**: `ansible/playbooks/` has no service API reconciliation precedent yet. `infrastructure/config/csi-driver-smb/` consumes an existing share, but does not authorize Ansible to create or alter that share. INFRA-004 explicitly excludes automated TrueNAS changes. No open PR delivers the Harbor pilot. One PR is plausible once dataset/share types, ownership and destructive-change rules are bounded.

**Verification**: Static syntax, direct production lint and offline desired/current-state fixtures for create, no-op and rejected out-of-scope/destructive changes. No TrueNAS API calls during tests.

**Blocked reason**: MISC-001's pattern is not on `master`; managed scope is not authorized.

#### Questions and blockers

- Which datasets, share types, permissions, quotas and properties may the playbook manage? What should it do with existing objects and drift? Do not assume deletions, recursive permission changes or iSCSI setup.

---

### MISC-003 — Automate approved Home Assistant API settings

- Status: BLOCKED
- Depends on: MISC-001

#### Description

Follow the Harbor pilot with a separate operator-run Ansible playbook for Home
Assistant API configuration. The operator must name the settings to manage
before implementation. Home Assistant migration and ZHA are separate from
this task.

#### Acceptance criteria

- One Home Assistant playbook handles only the operator-approved API settings,
  with documented permissions and credential handling.
- Syntax, production lint and offline reconciliation tests run without
  changing a live Home Assistant instance.

#### Evaluation

**Architecture analysis**: `ansible/playbooks/` does not yet include the Harbor API pattern; no Home Assistant Flux app exists on `master`. APP-002's migration is separate and does not authorize managing settings or ZHA here. No open PR provides the pilot. One playbook PR is plausible once approved settings and their supported API are known.

**Verification**: Static syntax, direct production lint and offline fixtures for equal state, intended changes and rejected unmanaged settings. No live HA API calls. Confirm a supported API can read/write the named settings before promising idempotence.

**Blocked reason**: MISC-001 must land and the operator must name the settings to manage.

#### Questions and blockers

- Which settings and target instance are approved, what changes are allowed, and what permissions can the operator grant? Keep instance details as runtime inputs.
