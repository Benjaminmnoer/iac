---
name: kubernetes-manifest-validation
description: Validate Kubernetes manifests and Helm releases for security misconfigurations, resource limits, network policies, and FluxCD GitOps patterns. Use when reviewing apps/ or infrastructure/ YAML files.
---

# Kubernetes Manifest Validation Skill

This skill performs static analysis on Kubernetes manifests and Helm releases to detect security issues, resource misconfigurations, and deviations from GitOps best practices. **Static analysis only** - no cluster changes are made.

## Quick Start

### In Pi Chat
```
/skill:kubernetes-manifest-validation validate all manifests
/skill:kubernetes-manifest-validation check for security issues in vaultwarden
```

### Manual Execution
```bash
cd .agents/skills/kubernetes-manifest-validation
./scripts/validate.sh apps
```

## Project Structure

### Controllers & Infrastructure
```
infrastructure/controllers/  # Base deployments (cert-manager, external-dns)
infrastructure/config/       # Configuration for controllers
cluster/                     # FluxCD Kustomizations (sync sources)
```

### Applications
```
apps/<app>/
├── kustomization.yaml       # Kustomize configuration
├── namespace.yaml           # Namespace definition
├── release.yaml            # HelmRelease or other resources
├── repository.yaml         # HelmRepository/OCIRepository
├── httproute.yaml          # Gateway API HTTPRoute (if external access)
└── *-secret.yaml           # SOPS-encrypted secrets
```

---

## Validation Tools

This skill runs multiple validation checks:

### 1. YAML Syntax Validation
```bash
yq eval '.' file.yaml
# or with Python
python3 -c "import yaml; yaml.safe_load(open('file.yaml'))"
```

**What it catches**: Invalid YAML syntax and structure issues.

### 2. SOPS Encryption Verification
Checks for encryption markers in secret files without decryption.

```bash
grep "ENC\[AES256_GCM" secret.yaml
grep "^# sops:" secret.yaml
```

**What it catches**: Unencrypted secrets, missing SOPS markers.

### 3. HelmRelease Validation
Validates FluxCD HelmRelease patterns and configuration.

**Checks**:
- Chart version pinning (no floating versions)
- Required fields present
- Remediation configuration

### 4. HTTPRoute Configuration
Validates Gateway API HTTPRoute setup.

**Checks**:
- Parent references configured
- Hostnames defined
- Backend refs valid

---

## Installation Requirements

### Tools Needed
```bash
# macOS
brew install yq

# Linux
pip install yq
# or with PyYAML
apt install python3-yaml
```

### Verify Installation
```bash
yq --version
# or
python3 -c "import yaml; print('yaml available')"
```

---

## FluxCD GitOps Patterns (Validated)

Your applications use **FluxCD HelmRelease** resources. This skill validates:

### ✅ Required HelmRelease Structure

```yaml
apiVersion: helm.toolkit.fluxcd.io/v2
kind: HelmRelease
metadata:
  name: vaultwarden
  namespace: vaultwarden
spec:
  releaseName: vaultwarden
  chart:
    spec:
      chart: vaultwarden
      version: "3.0.0"         # REQUIRED - pinned version
      sourceRef:               # REQUIRED - repository reference
        kind: HelmRepository
        name: vaultwarden
      interval: 50m            # Polling interval
  install:
    remediation:
      retries: 3              # RECOMMENDED - retry logic
    createNamespace: true     # If namespace creation needed
  values:                     # Chart configuration
    # Your values here
```

### ❌ Invalid Patterns to Detect

**1. Floating Chart Versions**
```yaml
# BAD - unpredictable deployments
spec:
  chart:
    spec:
      version: latest        # Will change unexpectedly!
      version: master        # Branch tracking not allowed
      version: main          # Development branch
```

**Fix**: Use pinned semantic versions:
```yaml
# GOOD - reproducible deployments
spec:
  chart:
    spec:
      version: "3.0.0"       # Pinned to specific release
```

**2. Missing SourceRef**
```yaml
# BAD - no repository reference
spec:
  chart:
    spec:
      chart: vaultwarden
      version: "3.0.0"
      # Missing sourceRef!
```

**Fix**: Always specify the repository:
```yaml
# GOOD - explicit repository
spec:
  chart:
    spec:
      chart: vaultwarden
      version: "3.0.0"
      sourceRef:
        kind: HelmRepository
        name: vaultwarden
```

---

## SOPS Secrets Validation (Critical)

### Required Markers in Secret Files

Every encrypted secret must have:

**1. SOPS Metadata Header**:
```yaml
# sops:
#   gpg:
#     - created_at: "2024-01-15T..."
#       expired: false
#       fp: <fingerprint>
#   unencrypted_suffix: _public
#  mac: ENC[AES256_GCM,data:...,type:str]
```

**2. Encrypted Values**:
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: vaultwarden-admin-creds
type: Opaque
stringData:
  admin-password: ENC[AES256_GCM,data:base64...,type:str]  # ENCRYPTED
```

### ❌ Invalid Patterns to Detect

**Plaintext Passwords**:
```yaml
# BAD - unencrypted secret
apiVersion: v1
kind: Secret
metadata:
  name: my-secret
stringData:
  password: "super-secret-123"  # SECURITY ISSUE!
```

**Missing SOPS Marker**:
```yaml
# BAD - no encryption marker
apiVersion: v1
kind: Secret
metadata:
  name: encrypted-secret
data:
  token: some-base64-value  # No ENC[... marker, not encrypted!
```

### ✅ Valid Pattern Example

```yaml
# GOOD - properly encrypted secret
# sops:
#   gpg:
#     - created_at: "2024-12-09T10:30:00Z"
#       fp: FINGERPRINT123
apiVersion: v1
kind: Secret
metadata:
  name: vaultwarden-admin-creds
  namespace: vaultwarden
type: Opaque
stringData:
  admin-password: ENC[AES256_GCM,data:7x8z9k...,iv:...]
```

**Validation Checks**:
1. ✅ File starts with `# sops:` marker
2. ✅ Contains `ENC[AES256_GCM` encrypted values
3. ✅ No plaintext passwords in common keys

---

## HTTPRoute Gateway API Validation

### Required HTTPRoute Structure

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: vaultwarden
  namespace: vaultwarden
spec:
  parentRefs:                # REQUIRED - gateway reference
    - name: gateway         # Cluster gateway name
      sectionName: https    # HTTPS listener
      port: 443
  hostnames:                 # RECOMMENDED - for TLS/SNI
    - "vaultwarden.kirintor.benjaminmnoer.dk"
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /
      backendRefs:           # REQUIRED - service reference
        - name: vaultwarden
          port: 80
```

### Validation Checks

| Check | Severity | Detection |
|-------|----------|-----------|
| Missing parentRefs | High | Must specify gateway |
| No hostnames defined | Medium | Needed for TLS/SNI |
| Invalid backendRefs | High | Must reference valid service |
| Missing port specification | Medium | Explicit ports required |

---

## Security Best Practices (Validated)

### Resource Limits

**Every workload should define resources**. Check if Helm chart includes defaults or must be specified:

```yaml
spec:
  values:
    container:
      resources:
        requests:
          memory: "128Mi"
          cpu: "100m"
        limits:
          memory: "512Mi"
          cpu: "500m"
```

### Pod Security Standards

Recommended security context (validate if specified):
```yaml
securityContext:
  runAsNonRoot: true
  readOnlyRootFilesystem: true
  allowPrivilegeEscalation: false
  capabilities:
    drop: ["ALL"]
```

### Network Exposure

**Prefer ClusterIP for internal services**:
```yaml
# GOOD - internal service
service:
  type: ClusterIP

# BAD - unnecessary external exposure
service:
  type: NodePort        # Only if absolutely necessary
  type: LoadBalancer    # Use Gateway API instead
```

---

## Detailed Validation Checks Summary

### Severity Levels

| Severity | Meaning | Action |
|----------|---------|--------|
| **Critical** | Blocker - must fix before commit | Fix immediately |
| **High** | Important security/configuration issue | Fix or document rationale |
| **Medium** | Best practice deviation | Address in next review cycle |
| **Low** | Style or optimization suggestion | Address when convenient |

### Check Categories

**YAML Validation**:
- ✅ Syntax validity (Critical)

**Security Checks**:
- ✅ SOPS encryption markers present (Critical)
- ✅ No plaintext secrets detected (Critical)
- ✅ Resource limits defined (High)
- ✅ Security context configured (Medium)

**GitOps Pattern Checks**:
- ✅ Chart version pinned (High)
- ✅ SourceRef specified (High)
- ✅ Remediation config present (Medium)
- ✅ HTTPRoute properly configured (High if external access)

---

## Workflow Integration

### Before Committing Changes

1. **Run validation**:
   ```bash
   ./scripts/validate.sh apps
   ```

2. **Review output** for:
   - ❌ Critical issues that must be fixed
   - ⚠️  Warnings needing review
   - ✅ Passed checks

3. **Fix issues** or document rationale

4. **Re-run validation** until clean

### When Adding New Apps

**Ask Pi**: `/skill:kubernetes-manifest-validation What files should I create for a new app deployment?`

**Expected guidance includes**:
1. Create app directory structure
2. Define namespace
3. Add HelmRelease with pinned version
4. Create HelmRepository reference
5. Encrypt all secrets with SOPS
6. Configure HTTPRoute if external access needed
7. Set resource limits
8. Run validation

### Example App Structure

```bash
mkdir -p apps/myapp
cat > apps/myapp/namespace.yaml << 'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: myapp
EOF

# Add HelmRelease, repository, secrets, HTTPRoute...
```

### Example Interaction

**User**: "I want to add a new application called 'dashboard'"

**Pi (with this skill)**:
1. Explains required file structure for apps
2. Points to `apps/vaultwarden/` or `apps/harbor/` as examples
3. Reminds about SOPS encryption for secrets
4. Explains HelmRelease requirements (pinned versions, sourceRef)
5. Guides on HTTPRoute configuration if needed
6. Suggests running validation after creation

---

## Files Validated

### Per-Application Files
```
apps/<app>/
├── kustomization.yaml       # Checked for syntax and structure
├── namespace.yaml           # Validated as proper K8s resource
├── release.yaml            # HelmRelease validated extensively
├── repository.yaml         # HelmRepository/OCIRepository checked
├── httproute.yaml          # Gateway API configuration validated
└── *-secret.yaml           # SOPS markers verified (all secret files)
```

### Cluster Configuration
```
cluster/
├── .sops.yaml              # SOPS config reference
├── apps.yaml               # FluxCD Kustomization order check
└── infrastructure.yaml     # Infrastructure Kustomization order
```

---

## Customization

### SOPS Configuration

Encryption backend configured in `cluster/.sops.yaml`. Do not modify unless changing encryption keys.

### Validation Thresholds

The `scripts/validate.sh` script uses pattern matching and can be customized to:
- Add new security checks
- Modify severity levels
- Add custom patterns for your use case

---

## Validation Script Details

The `scripts/validate.sh` script performs 5 validation steps:

1. **YAML syntax** - Validates all YAML files
2. **SOPS encryption** - Checks secret files for markers
3. **HelmRelease versions** - Validates no floating versions
4. **Resource limits** - Checks if resources are defined
5. **HTTPRoute config** - Validates Gateway API setup

**Usage**:
```bash
./scripts/validate.sh              # Validates apps/
./scripts/validate.sh ./apps       # Custom path
```

**Exit codes**:
- `0` - All checks passed (may have warnings)
- `1` - Critical errors found

---

## Limitations (Static Analysis Only)

| Limitation | Impact | Workaround |
|------------|--------|------------|
| No cluster connectivity | Cannot verify actual state | Check FluxCD sync status in GitOps dashboard |
| SOPS not decrypted | Cannot verify secret contents | Trust GPG key management and encryption process |
| No Helm chart validation | Cannot verify chart exists/valid | Ensure repositories accessible during CI |
| No kubectl available | Cannot do server-side dry-run | Use `--dry-run=client` if kubectl installed |
| No certificate validation | Cannot check cert validity | Monitor cert-manager in cluster |

**For runtime validation**, Kubernetes cluster must be accessible with `kubectl` and proper RBAC permissions. This skill validates manifest quality only.

---

## Related Skills

- **terraform-validation**: For validating Terraform code that provisions the cluster
- **ansible-validation**: For validating Ansible playbooks if configuring cluster nodes

---

## References

- [FluxCD HelmRelease Docs](https://fluxcd.io/flux/components/helm/helmreleases/)
- [Gateway API HTTPRoute](https://gateway-api.sigs.k8s.io/api-types/httproute/)
- [SOPS Encryption](https://github.com/mozilla/sops)
- [Kubernetes Security Context](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)
- [Helm Best Practices](https://helm.sh/docs/chart_best_practices/)

---

**Remember**: This skill performs static analysis only. It validates manifest quality, GitOps patterns, and catches security issues but does not deploy to clusters or validate actual runtime state.
