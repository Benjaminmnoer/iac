# Security Policy

## Scope
This repository holds infrastructure-as-code, and notes for a personal homelab—not a released software product. Security controls below are personal baseline standards rather than a formal SLA.

---
## Related Documents
- **Development practices**: See `AGENTS.md` for development security guidelines and code review requirements.
- **Domain terminology**: See `GLOSSARY.md` for concept definitions.

## Secrets & Git Hygiene
- Never commit `.env`, private keys, SSH configs, or backup archives (`.tar.gz`, `.sql`); keep `.env.example` with variable names only.
- Generate credentials with a CSPRNG (e.g., `openssl rand`) and encrypt with SOPS (config: `cluster/.sops.yaml`, public key: `cluster/.sops.pub.asc`) or store in Vaultwarden.
- SOPS secrets must live under `apps/` or `infrastructure/` to remain within FluxCD decryption scope.
- Keep container/agent rules strict: no secrets in prompts or generated files, and isolate internal databases on non-routable networks.
- All changes to `master` require pull request review; direct pushes prohibited per `AGENTS.md`.

## Network & Ingress
- **Remote admin access:** Prefer a mesh VPN / ZTNA (e.g., Tailscale/Headscale or Twingate) with ACLs over exposed management ports.
- **Published apps:** Only accessible on local network. Wireguard is used to access if outside network.
- **Segmentation:** Separate trusted, IoT, and guest VLANs; default-deny inter-VLAN traffic and restrict host firewalls (e.g., UFW).

## Host & Container Hardening
- Principle of least privilege: Run unprivileged containers/LXCs where possible, mount media read-only.
- Enable unattended OS security upgrades and track CVEs affecting exposed services.
- Alert on discrete auth/privilege events (e.g., SSH/sudo hooks) in addition to metric dashboards.
- Pin container images by digest (`sha256:abc123...`) and software versions by tag where possible; avoid `latest` tags.

---
## Automated Security Scanning
Infrastructure code scanned with tfsec and checkov during development workflow for credential exposure, security misconfigurations, and compliance violations.

---
## Reporting Issues in This Repo
- Do not open public issues for accidentally committed secrets or config flaws.