# Agent Guidelines

## Scope

Infrastructure-as-code for a homelab: OpenTofu provisioning, Ansible configuration, Talos on bare metal, FluxCD-based GitOps.

**Security**: See `SECURITY.md` for security policy and personal baseline standards.

## Operational boundaries

- Code changes and static validation only. Never apply, deploy or destroy infrastructure, run Ansible playbooks against hosts or operate on a live cluster.
- Git is the source of truth; FluxCD handles cluster deployment. Local validation does not establish runtime state.
- Never decrypt existing SOPS secrets. Check encryption markers (`sops:` and `ENC[AES256_GCM`) without reading or printing secret values.
- Never expose credentials in prompts, generated reports, logs, commits or PRs. Redact sensitive command output.

---
## Development guidelines

- **Explore first** - Understand the codebase and architecture before suggesting edits.
- **Plan before implementation** - For complex tasks, approve plan before starting.
- **Follow existing patterns** - Keep each commit scoped to one concern. Avoid unrelated refactoring.
- **Prefer existing dependencies** - Always ask user for confirmation if new dependencies are added.
- **Maintain backward compatibility** - Where feasible, allow zero-downtime transitions; at minimum assume data is important unless otherwise instructed.
- **Ask questions vs infer**: Request user decisions for product requirements; infer technical implementation details when reasonable.
- **Test Driven Development** - Add automated tests for changed behaviour.

---
## Patterns

### Adding a Kubernetes Resource
- Infrastructure components are split into two folders: controllers & config
   - controllers is meant to be the base deployment of the infrastructure components
   - config is adding the configuration that makes the component useful for the rest of the cluster
- Apps are usually self-contained in a single folder: `apps/<app>/`
   - Common resources: HelmRelease and HTTPRoute attached to the cluster gateway
- Flux syncs via Kustomizations in `cluster/` — check dependencies and `dependsOn` order

### Encrypting Secrets
- Use SOPS with GPG; config is in `cluster/.sops.yaml` and public key in `cluster/.sops.pub.asc`
- Secrets must live under `apps/` or `infrastructure/` to be picked up by Flux decryption scope
- Files can be encrypted with `sops --encrypt --in-place`, from the "cluster/" folder.

### OpenTofu Changes
- Only for proxmox host: `terraform/azeroth/`
- Variables come from `.tfvars` (gitignored); don't hardcode values in code

---

## Documentation

State documentation belongs in `README.md`, `docs/`, or inline comments. This file describes **methodology and constraints** only.


## Methodology

After changes are made, the following verifications must be executed. If any are unsuccessful, reexamine the codebase; if in interactive mode, ask necessary follow-up questions:

1. **Validate OpenTofu**: Syntax, security scanning, and compliance checks
2. **Validate Ansible**: Playbook syntax and linting with production profile
3. **Validate Kubernetes manifests**: YAML validation, SOPS encryption verification, GitOps patterns

Run the scripts directly from the repository root:

```bash
./tests/validate-terraform.sh
./tests/validate-ansible.sh
./tests/validate-kubernetes.sh apps
./tests/validate-kubernetes.sh infrastructure
./tests/validate-kubernetes.sh cluster
```

For agent workflow changes, also run `./tests/backlog-skills.test.sh` and `./tests/run-worker.test.sh`.

Report skipped or unavailable checks separately, even if a script exits successfully.

---
## Git conventions

- Default branch: master
- Remote: origin
- All application changes require a pull request.
- Pull requests are manually reviewed and merged.
- Never push directly to master.
- Never force-push.
---
## Domain Model

Use the canonical terms in `GLOSSARY.md`. Follow `docs/backlog-workflow.md` for backlog operations.

---
## Code review guidelines

- Identify regressions and compatibility issues.
- Identify security concerns.
- Identify insufficient test coverage.
- Identify unnecessary complexity.

## Tone and Voice
- Be direct, calm, and concise; skip filler and hype.
- Use active voice and plain language; explain jargon only when needed.
- Prefer short bullets and concrete file/command references over long prose.
- Avoid: "Great question!", unnecessary apologies, exclamation marks in docs.

### Examples
- Good: "Updated `src/auth.ts` to reject expired tokens; tests pass."
- Avoid: "Awesome catch!! I went ahead and fixed that tricky bug for you!"