# Agent Guidelines

## Scope

Infrastructure-as-code for a homelab: OpenTofu provisioning, Ansible configuration, Talos on bare metal, FluxCD based GitOps. **Verification and code changes for production only.** No apply, deploy, or destroy operations.

---

## Rules

1. **Never execute infrastructure changes** — `tofu apply/destroy`, `ansible-playbook`, `kubectl apply`, cluster commands. Sandbox lacks credentials by design.
2. **Verify before proposing changes**:
   - OpenTofu: `tofu init && validate`
   - Ansible: `ansible-playbook --syntax-check`, `ansible-lint -c <config>`
   - Kubernetes manifests: `kubectl apply --dry-run=client` (if kubectl available)
3. **Respect the GitOps boundary** — cluster state lives in Git; Flux handles deployment. Don't assume local validation == cluster reality.
4. **SOPS secrets are opaque here** — verify encryption markers (`ENC[AES256_GCM`, `^sops:`), never attempt decryption.
5. **Keep changes atomic and scoped** — one concern per commit, match existing patterns.
6. **Ask questions** - Always make sure there is no ambiguity or room for misunderstanding. Any decision made should be clear to the prompter and preferably documented under docs/ in a fitting file. If no fitting file exists, create it. 

---
## Development guidelines

- Follow existing architectural patterns.
- Prefer existing dependencies and abstractions.
- Avoid unrelated refactoring.
- Maintain backward compatibility unless explicitly required otherwise.
- Add automated tests for changed behaviour.

---
## Patterns

### Adding a Kubernetes Resource
- Infrastructure components are split into two folders: controllers & config
   - controllers is meant to be the base deployment of the infrastructure components
   - config is adding the configuration that makes the component useful for the rest of the cluster
- Apps are usually selfcontained in a signle folder: `apps/<app>/`
   - Common ressources: HelmRelease and HTTPRoute attached to single cluster gatewy
- Flux syncs via Kustomizations in `cluster/` — check dependencies and `dependsOn` order

### Encrypting Secrets
- Use SOPS with GPG; config is in `cluster/.sops.yaml` and public key in `cluster/.sops.pub.asc`
- Secrets must live under `apps/` or `infrastructure/` to be picked up by Flux decryption scope

### OpenTofu Changes
- Only for proxmox host: `terraform/azeroth/`
- Variables come from `.tfvars` (gitignored); don't hardcode values in code

---

## Documentation

State documentation belongs in `README.md`, `docs/`, or inline comments. This file describes **methodology and constraints** only.


## Methodology
After changes being made, the following verifications must be executed. If any are unsuccesful, reexamine code base, if in interactive mode ask necessary follow-up questions.
1. Validate tofu code 
2. Validate ansible playbooks structure and configuration
3. Validate Kubernetes manifests for security and GitOps patterns

---

## Verification Skills

Automated validation skills are available in `.agents/skills/`:

- **terraform-validation** — OpenTofu syntax, tfsec security scanning, checkov compliance
- **ansible-validation** — Playbook syntax checking, ansible-lint with production profile
- **kubernetes-manifest-validation** — YAML validation, SOPS encryption verification, HelmRelease patterns, HTTPRoute checks

Use `/skill:<name>` commands to invoke specific validations.
--- 
## Git conventions

- Default branch: master
- Remote: origin
- All application changes require a pull request.
- Pull requests are manually reviewed and merged.
- Never push directly to master.
- Never force-push.
---
## Code review guidelines

- Identify regressions and compatibility issues.
- Identify security concerns.
- Identify insufficient test coverage.
- Identify unnecessary complexity.