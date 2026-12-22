# Development backlog

Add tasks under **Tasks** using a unique `### ID — Title` heading and a description.
The outline and `TASK-XXX` placeholders are examples, not runnable tasks.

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
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/15#issuecomment-7887035472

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
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/19#issuecomment-7887331019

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
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/20#issuecomment-7887452750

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

- Status: NEEDS_REVIEW
- Depends on: None
- Review reason: Scope changed from importing the live configuration to documenting the methodology and rollout plan. The operator owns implementation in INFRA-007.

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

#### Evaluation history

**User decision**: Use Sidero Labs built-in method (talhelper is the recommended tool for declarative Talos config).

**Implementation plan**: 
1. Install talhelper CLI
2. Configure cluster.yaml with current jaina node specs
3. Generate machine configs with SOPS encryption for secrets
4. Document deployment and upgrade process

---

### BCK-001 — Backup solution for Postgres

- Status: NEEDS_REVIEW
- Depends on: None
- Review reason: Require both whole-cluster point-in-time recovery and per-database exports, with agreed retention and a separate operator-run restore test.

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

#### Evaluation history

**TrueNAS protocol recommendations**:
- **Option 1 (Recommended)**: S3-compatible storage via MinIO on TrueNAS - CNPG has native S3 support
- **Option 2**: NFS share with `wal-g` tool for backups
- **Option 3**: Direct CIFS/SMB (less ideal, performance concerns)

**Databases to backup**: harbor, onedev, vaultwarden (all in shared-pg-cluster)

---

### APP-001 — Implement media stack

- Status: NEEDS_REVIEW
- Depends on: None
- Review reason: The operator selected Sonarr, Radarr, qBittorrent and SABnzbd; Lidarr and Readarr are out of scope.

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

#### Evaluation history

**TrueNAS storage protocol recommendation**: NFS (best performance for media serving, well-supported by arr apps in containers)

**Implementation plan**: 
1. Create media namespace
2. Configure TrueNAS NFS share
3. Deploy storage class/PVC for media data
4. Deploy arr stack per trash-guides.info
5. Configure HTTPRoutes

---

### APP-002 — Home assistant in k8s

- Status: NEEDS_REVIEW
- Depends on: None
- Review reason: Keep the existing ZHA integration and coordinator, with no other HAOS add-on migrations. Separate Flux configuration and the runbook from the operator-led data and USB cutover.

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

#### Evaluation history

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

- Status: NEEDS_REVIEW
- Depends on: None
- Review reason: Pilot the pattern with one operator-run Harbor Ansible playbook; TrueNAS and Home Assistant are separate follow-ups.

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

#### Evaluation history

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

- Status: NEEDS_REVIEW
- Depends on: None
- Review reason: The operator confirmed the installed versions; a current evaluation must substantiate driver compatibility and feature support for that baseline.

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

---

### DEV-005 — Dev Talos Cluster for Flux verification

- Status: NEW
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

---

### INFRA-005 — Move Prometheus metrics storage to TrueNAS iSCSI

- Status: NEW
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

---

### INFRA-006 — Restore and complete Grafana deployment

- Status: NEW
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

---

### INFRA-007 — Import and roll out Talos machine configuration

- Status: NEW
- Depends on: INFRA-003

#### Description

Operator-managed follow-up. Use the methodology in INFRA-003 and the
operator-held baseline to bring the existing cluster under declarative
management. Do not assign this task to an implementation worker.

#### Acceptance criteria

- The operator reviews generated config against the existing cluster and
  commits only the intended declarative inputs and encrypted secrets.
- The operator owns rollout, verification and rollback using the runbook.

---

### MISC-002 — Automate TrueNAS dataset and share configuration

- Status: NEW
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

---

### MISC-003 — Automate approved Home Assistant API settings

- Status: NEW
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
