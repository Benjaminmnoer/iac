# Development backlog

Add tasks under **Tasks** using a unique `### ID — Title` heading and a description.
The outline and `TASK-XXX` placeholders are examples, not runnable tasks. See the
[backlog workflow](README.md#development-backlog) for all fields and usage. Keep
original requirements and user answers; the coordinator appends findings and state.

## Evaluation

- Status: PENDING
- Session: -
- Target branch: -
- Base commit: -
- Evaluated against: -
- Last evaluated: -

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

- Status: NEW
- Depends on: None

#### Description

A new workflow must be created, using this TODO.md as the main progress tracker.
The agent then takes each individual task, analyzes if the task is in a workable condition. The entire todo file must be analyzed before progressing to task implementation. For each task, a new git worktree is created for that specific task and the agent works until the  task is done. The agent then pushes the code to a remote branch and a pr is created. On the pr, the agent then adds the comment "@codex review", so a review process from Codex is started. PR will be closed manually once I have reviewed.
If task is not in a workable condition, either because it requires clarifications are needs to be further broken down, those comments are added to todo.md. General State of tasks is tracked in todo.md, including links to pr.

Suggest structure of todo.md, prompt to agent and if any agent skills are needed for this.

#### Acceptance criteria

- Easy to start workflow with developer out of the loop.
- Once workflow is complete, a series of PRs available to review

---

### DEV-002 — Local verification

- Status: NEW
- Depends on: None

#### Description

The current repository holds a few verification scripts hidden behind agent skills. These verifications should be more in-grained into the development cycle and a requirement for PR to be closed. Much of the current testing is done when deployments are made. Create different levels of tests

#### Acceptance criteria

- Describe the expected behaviour.

---

### DEV-003 — Continuous integration

- Status: NEW
- Depends on: INFRA-001

#### Description

Implement relevant CI pipeline for this repo 

#### Acceptance criteria

- Describe the expected behaviour.

---

### DEV-004 — Continuous integration

- Status: NEW
- Depends on: DEV-003

#### Description

Static analysis of configuration should be performed on every PR. If unacceptable findings, block PR 

#### Acceptance criteria

- Describe the expected behaviour.

---

### INFRA-001 - Self hosted gitserver 

- Status: NEW
- Depends on: None

#### Description

Previous implementation In This repo was one dev. In the backlog readiness check, analyze and present options. When chosen, rewrite task description so it fits specific tech

#### Acceptance criteria

- Describe the expected behaviour.

---

### INFRA-002 - Monitoring and metrics setup

- Status: NEW
- Depends on: None

#### Description

Need metrics server and dashboarding tool. E.g. promotheus and grafana. Analyze possibilities, suggest setup and rewrite task/split into multiple as needed.

#### Acceptance criteria

- Describe the expected behaviour.

---

### INFRA-003 - Talos machine configuration in git

- Status: NEW
- Depends on: None

#### Description

The only part of the homelab not stored in git is the machine configuration of Talos nodes. Implement method for storing config in git while keeping secrets secret

#### Acceptance criteria

- Describe the expected behaviour.

---

### BCK-001 — Backup solution for Postgres

- Status: NEW
- Depends on: None

#### Description

CNPG must create regular backups to Truenas. 
Backup testing strategy must also be described

#### Acceptance criteria

- Backup/restore procedures verified functional

---

### BCK-002 — Backup persistent volumes

- Status: NEW

#### Description

Describe a task with intentionally incomplete requirements.

#### Acceptance criteria

- Describe the expected behaviour.

---

### TASK-XXX — Task name

- Status: NEW
- Depends on: None

#### Description

Describe the desired functionality.

#### Acceptance criteria

- Describe the expected behaviour.

---

### APP-001 — Implement arr stack

- Status: NEW
- Depends on: None

#### Description

Describe the desired functionality.

#### Acceptance criteria

- Describe the expected behaviour.

---

### APP-002 — Home assistant in k8s

- Status: NEW
- Depends on: None

#### Description

HAOS is currently hosted in azeroth proxmox. I want to move it to the jaina Talos node, where I will put the ZigBee connector. Suggest method for migration and implement fluxcd structure in apps/homeassistant/

#### Acceptance criteria

- Describe the expected behaviour.

---

### MISC-001 — API configuration

- Status: NEW
- Depends on: None

#### Description

Multiple elements of the homelab (Harbor, TrueNAS, Home assistant etc) is only configurable through API and not through declarative k8s

#### Acceptance criteria

- Describe the expected behaviour.