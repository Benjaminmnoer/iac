# Self-Hosted Git Server Analysis

## Executive Summary

**Recommendation: GitLab CE** (Community Edition)

After analyzing alternatives including Gitea/Forgejo, OneDev, and Codeberg-based solutions, GitLab CE provides the best balance of features, maturity, and CI/CD capabilities for a homelab environment focused on infrastructure-as-code with automated verification workflows.

---

## Requirements

### Primary Requirements

- ✅ Self-hosted git repository hosting
- ✅ CI/CD pipeline execution (for `scripts/test.sh` validation)
- ✅ Pre-commit hooks support (future DEV-004 integration)
- ✅ REST API for automation (MISC-001 Ansible tasks)
- ✅ Issue tracking and project management
- ✅ Markdown wiki/documentation

### Secondary Requirements

- Single-instance deployment suitable for homelab
- Low resource footprint (~5-10GB RAM acceptable)
- Active development community
- Docker/Kubernetes deployment options
- Easy GitHub migration path

### Non-Requirements

- High availability clustering (single-node cluster)
- Enterprise-grade RBAC (simple user/group model sufficient)
- On-premises compliance certifications

---

## Solution Comparison

### 1. GitLab CE (Community Edition) ⭐ Recommended

**Status:** ✅ **SELECTED**

| Aspect | Details |
|--------|---------|
| Architecture | Monolith application with PostgreSQL, Redis, Gitaly |
| Resource Requirements | Min: 4GB RAM / Rec: 8GB RAM; ~5-10GB disk |
| Kubernetes Deployment | Official Helm chart (gitlab/charts/gitlab) |
| License | MIT / SSPL |

#### Pros

✅ **Mature CI/CD system** - GitLab CI with `.gitlab-ci.yml` files, supports:
- Docker-in-Docker for building images
- Kubernetes executors (runs jobs in cluster)
- Auto-deploy features for GitOps workflows

✅ **Active ecosystem**:
- Official Helm chart with 20M+ weekly downloads
- Extensive documentation and community support
- Regular security updates

✅ **GitHub migration tools**:
- Native import from GitHub (API-based or git clone)
- Preserves issues, labels, and commit history

✅ **Integrated tooling**:
- Issue tracking, merge requests, code review
- Container registry included
- Package registry for artifacts
- Built-in documentation/wiki

✅ **Kubernetes integration**:
- Native Kubernetes runner support
- Can deploy as single service or split microservices
- ServiceMonitor for Prometheus metrics

#### Cons

❌ **Resource heavy** - Requires 4-8GB RAM minimum, more than alternatives
❌ **Complex architecture** - Many interconnected services (sidekiq, puma, nginx, postgres, redis)
❌ **Single tenant focus** - Not designed for multi-cluster federation

#### Homelab Fit

```yaml
# Typical homelab deployment resources
resources:
  requests:
    memory: "4Gi"
    cpu: "2"
  limits:
    memory: "8Gi"
    cpu: "4"
    
# Storage for git repos, CI cache, artifacts
persistence:
  size: "50Gi"
  storageClassName: local-path  # or csi-driver-smb for network storage
```

**Verdict:** Best choice given **CI/CD requirements** are primary driver. The resource overhead is acceptable for a single homelab instance.

---

### 2. Gitea / Forgejo

**Status:** ⚠️ Considered but rejected

**Forgejo** is a community fork of Gitea focused on freedom and stability.

| Aspect | Details |
|--------|---------|
| Architecture | Single binary (Go), very lightweight |
| Resource Requirements | Min: 512MB RAM / Rec: 1GB RAM |
| Kubernetes Deployment | Simple deployment, no complex dependencies |
| License | MIT |

#### Pros

✅ **Extremely lightweight** - ~50-100MB RAM in practice
✅ **Simple deployment** - Single binary or simple Docker container
✅ **Fast performance** - Instant page loads even on low-end hardware
✅ **Git hooks support** - Pre-receive, post-receive hooks available
✅ **Active development** - Forked from Gitea, strong community

#### Cons

❌ **Limited CI/CD**:
- Native Actions (`gitea-actions`) still maturing (beta as of 2024)
- Limited Docker-in-Docker support
- Less mature than GitLab CI

❌ **Smaller ecosystem**:
- Fewer marketplace integrations
- Less enterprise tooling support
- Smaller community compared to GitLab

❌ **Migration effort**:
- GitHub import possible but manual steps required
- No native issue/label importer

#### Homelab Fit

While excellent for pure git hosting, the **CI/CD gap** makes it unsuitable as primary choice. Could be considered if:
- CI/CD requirements removed from scope
- Resource constraints become critical (<2GB RAM available)

---

### 3. OneDev

**Status:** ⚠️ Previous implementation, analyzing migration rationale

| Aspect | Details |
|--------|---------|
| Architecture | Single Java application with embedded database options |
| Resource Requirements | Min: 1-2GB JVM heap / Rec: 4GB RAM |
| Kubernetes Deployment | Docker container (no official Helm chart) |
| License | AGPL-3.0 |

#### Pros (Why it was chosen before)

✅ **All-in-one features**:
- Built-in CI/CD with pipeline-as-code
- Artifact repository (NPM, Maven, Docker, etc.)
- Issue tracking and kanban boards

✅ **Modern UI** - React-based frontend, clean interface

✅ **Lightweight compared to GitLab**:
- Single Java process (vs GitLab's many services)
- Embedded PostgreSQL option reduces dependencies

#### Cons (Why migrating away)

❌ **Development concerns**:
- Less active development (last major release 2023)
- Smaller community and fewer third-party integrations
- Limited Helm chart support (community-maintained only)

❌ **CI/CD limitations**:
- Pipeline syntax less mature than GitLab CI
- Fewer built-in job types
- Limited Docker-in-Docker support

❌ **Ecosystem gap**:
- No official Kubernetes runner
- Limited documentation for advanced use cases
- Smaller security research community

#### Migration Rationale

Moving from OneDev to GitLab CE provides:
1. **More mature CI/CD system** - Better for automated validation workflows (DEV-003, DEV-004)
2. **Official Helm chart** - Easier upgrades and configuration management
3. **Larger ecosystem** - Better integration with Flux, Prometheus, etc.
4. **GitHub migration tools** - Native import preserves history

---

### 4. Other Considered Solutions

#### Codeberg (Forgejo-based)

- Cloud-hosted option, not self-hosted
- Good for backup/sync but doesn't meet self-host requirement

#### Bitbucket Server / Data Center

- ❌ Heavy resource requirements (>8GB RAM)
- ❌ Commercial license required
- ❌ Atlassian acquisition concerns
- **Verdict:** Not suitable for homelab

#### Gerrit

- ❌ Code review focus, not general-purpose git hosting
- ❌ Complex setup and maintenance
- ❌ Steep learning curve
- **Verdict:** Wrong use case

---

## Resource Comparison Table

| Solution | Min RAM | Rec RAM | Disk (base) | K8s Complexity | CI/CD Maturity |
|----------|---------|---------|-------------|----------------|----------------|
| GitLab CE | 4GB | 8GB | 20-50GB | High (many services) | ⭐⭐⭐⭐⭐ |
| OneDev | 1GB | 2GB | 10-20GB | Medium (single app) | ⭐⭐⭐⭐ |
| Gitea/Forgejo | 512MB | 1GB | 5-10GB | Low (simple deploy) | ⭐⭐☆ |

*CI/CD Maturity: ★ = Beta, ★★★★+ = Production Ready*

---

## GitLab CE Implementation Plan

### Phase 1: Deployment (This PR)

1. **Deploy GitLab CE via Helm**
   - Chart: `gitlab/charts/gitlab` v7.x (latest stable)
   - Namespace: `gitlab`
   - Storage: `local-path` or migrate to SMB shares later
   
2. **Resource Configuration**
   ```yaml
   gitlab:
     global:
       http:
         tls:
           auto: true  # Let cert-manager handle certificates
       
     redis:
       master:
         resources:
           requests:
             memory: "512Mi"
             cpu: "100m"
           
     postgresql:
       primary:
         resources:
           requests:
             memory: "1Gi"
             cpu: "500m"
   ```

3. **Persistence**
   - Use `local-path` for development/testing
   - Consider `csi-driver-smb` for production (TrueNAS integration)
   - ~50GB storage allocation initially

4. **HTTPRoute Configuration**
   - Add Gateway API route for external access: `gitlab.<domain>`
   - TLS via cert-manager automated certificates

### Phase 2: CI/CD Integration (Follow-up task)

1. Configure Kubernetes runner for in-cluster job execution
2. Migrate `scripts/test.sh` to `.gitlab-ci.yml`
3. Implement pre-commit hook infrastructure

### Phase 3: Migration from GitHub

1. Use GitLab's import tool or manual git clone
2. Preserve commit history and issue labels
3. Update FluxCD source repository URLs
4. Migrate CI pipelines (GitHub Actions → GitLab CI)

---

## Security Considerations

### Default Credentials

- First-time setup requires admin password set via UI
- **Action:** Change default password immediately after initial deployment
- Store credentials securely (SOPS-encrypted Secret if needed for automation)

### Network Exposure

- **Not recommended** to expose directly to internet without:
  - Proper TLS termination (cert-manager handles this)
  - Firewall rules limiting source IPs
  - Consider reverse proxy with authentication

### Homelab Best Practices

1. Use internal DNS (`gitlab.internal`) for cluster access
2. Restrict external access via firewall rules if needed
3. Enable two-factor authentication for admin accounts
4. Regular backups of PostgreSQL database and Git repositories

---

## Conclusion

**GitLab CE is recommended** for this homelab environment because:

1. ✅ **CI/CD requirements are primary driver** - GitLab CI is production-ready with Kubernetes executor support
2. ✅ **Maturity and ecosystem** - Official Helm chart, extensive documentation, active security research community
3. ✅ **Migration path from OneDev/GitHub** - Native import tools available
4. ⚠️ **Resource trade-off accepted** - 8GB RAM is reasonable for a homelab server with other services

The modular architecture of our infrastructure controllers approach allows GitLab to be deployed as a separate concern, keeping Prometheus/monitoring stack independent and upgradeable separately.

---

## Appendix: OneDev to GitLab Migration Notes

If deploying alongside OneDev temporarily:

1. **Import repositories**: `git clone --mirror` from OneDev, push to GitLab
2. **Migrate issues**: Manual export/import or use third-party tools
3. **Update FluxCD sources**: Change repository URLs in Kustomizations
4. **CI pipeline conversion**: `.gitlab-ci.yml` format different from OneDev pipelines

**Recommended approach:** Deploy GitLab CE alongside OneDev temporarily, migrate projects incrementally, decommission OneDev after validation.

---

## References

- GitLab Helm Chart: https://docs.gitlab.com/ee/install/kubernetes/
- Forgejo (Gitea fork): https://forgejo.org/
- OneDev: https://www.onedev.io/
- GitLab CI vs GitHub Actions: https://docs.gitlab.com/ee/ci/testing/test_infrastructure.html
