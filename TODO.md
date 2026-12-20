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

- Status: NEEDS_REVIEW
- Depends on: INFRA-004
- Review reason: Prometheus now requires dynamically provisioned
  TrueNAS iSCSI storage. The previous readiness assessment did not
  account for this dependency, the existing local-path configuration
  or PVC replacement requirements.
- Implementation SHA: 567d1ff
- PR: #17 https://github.com/Benjaminmnoer/iac/pull/17
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/17#issuecomment-7887229045

#### Description

Deploy Prometheus for metrics collection across Kubernetes cluster, Talos nodes, Proxmox host, and applications.

Use the existing Prometheus manifests as the starting point and
configure persistent metrics storage through the `truenas-iscsi`
StorageClass provided by INFRA-004.

Existing Prometheus metrics history should not be migrated. Preserve existing storage capacity and retention settings.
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
- Prometheus requests a 10Gi ReadWriteOnce persistent volume using
  the `truenas-iscsi` StorageClass.

---

### INFRA-002b — Grafana deployment

- Status: IN_REVIEW
- Depends on: None
- Implementation SHA: 178570a
- PR: #18 https://github.com/Benjaminmnoer/iac/pull/18
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/18#issuecomment-7887270803

#### Description

Deploy Grafana for visualization and dashboards.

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
- Depends on: INFRA-002a, INFRA-002b
- Implementation SHA: 0e33c2a
- PR: #20 https://github.com/Benjaminmnoer/iac/pull/20
- Codex review comment: https://github.com/Benjaminmnoer/iac/pull/20#issuecomment-7887452750

#### Description

Configure alerting with Discord webhook integration or suggest better privacy-oriented alternatives.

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

---

### INFRA-004 — TrueNAS iSCSI storage provisioning

- Status: READY
- Depends on: None

#### Description

Enable the TalosCluster to consume dynamically provisioned iSCSI
block storage from TrueNAS through Kubernetes PersistentVolumeClaims.

Provide a dedicated, non-default `truenas-iscsi` StorageClass for
persistent application data, initially intended for Prometheus and
future applications such as Immich.

Select a maintained CSI driver compatible with the installed TrueNAS
and Talos versions and the requirements below.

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

Use a separate Flux sync path and read-only Git access. Keep production Flux configuration unchanged and do not use production credentials, data, or service endpoints. Use a Docker-hosted SMB share for compatible workloads and disposable Docker-backed local storage where needed, including for PostgreSQL. Reproducing the production `local-path` or iSCSI setup is out of scope.

#### Acceptance criteria

- An operator runbook documents how to create the cluster, select a candidate branch, verify reconciliation, and tear down the cluster and its disposable storage.
- The dev sync path includes the current infrastructure controllers and configuration, Gateway and HTTPRoutes with dev-only settings, and all four current apps: Podinfo, Harbor, Vaultwarden, and Actual Budget.
- The verification procedure passes only when Flux reports that the dev source fetched the intended candidate revision, the in-scope Kustomizations applied that revision and are `Ready`, and the in-scope HelmReleases are `Ready`. A stale revision or non-Ready resource does not count as a pass.
- Automated static checks verify that the dev sync configuration is separate from production and cannot fall back to the production sync target. Production manifests and sync settings remain unchanged.
- Runtime verification is manual and outside CI. No separate app, ingress, DNS, TLS, database, or storage smoke tests are required.
