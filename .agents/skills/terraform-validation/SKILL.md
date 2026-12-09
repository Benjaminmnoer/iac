---
name: terraform-validation
description: Validate OpenTofu/Terraform code using tofu validate, tfsec, and checkov for security scanning and misconfiguration detection. Use when reviewing or modifying .tf files.
---

# Terraform/OpenTofu Validation Skill

This skill performs static analysis on OpenTofu/Terraform infrastructure code to catch misconfigurations, security issues, and syntax errors before deployment. **Static analysis only** - no infrastructure changes are executed.

## Quick Start

### In Pi Chat
```
/skill:terraform-validation validate my terraform changes
/skill:terraform-validation check for security issues in homeassistant.tf
```

### Manual Execution
```bash
cd .agents/skills/terraform-validation
./scripts/validate.sh terraform/azeroth
```

## Validation Tools

This skill runs three validation tools in sequence:

### 1. OpenTofu/Terraform Validation
Checks syntax errors, invalid references, and type mismatches.

```bash
tofu init -backend=false && tofu validate
# or if terraform is installed instead of tofu
terraform init -backend=false && terraform validate
```

**What it catches**:
- Syntax errors in HCL
- Invalid resource references
- Variable type mismatches
- Missing required arguments

### 2. tfsec Security Scanning
Detects security vulnerabilities in Terraform code.

```bash
tfsec terraform/azeroth --soft-fail
```

**Configuration**: `terraform/.tfsec.yml` defines disabled rules for homelab context.

**What it catches**:
- Hardcoded credentials
- Insecure protocols
- Overly permissive access controls
- Missing encryption

### 3. checkov Infrastructure Security
Scans for misconfigurations and compliance violations.

```bash
checkov -d terraform/azeroth --soft-fail
```

**Configuration**: `terraform/.checkov.yml` defines skipped checks.

**What it catches**:
- Resource configuration issues
- Compliance violations
- Best practice deviations

---

## Installation Requirements

### Tools Needed
```bash
# macOS
brew install opentofu tfsec
pip install checkov

# Linux - follow official guides:
# https://opentofu.org/docs/intro/install/
# https://tfsec.dev/docs/installation/
# https://www.checkov.io/2.Guide/Installation.html
```

### Verify Installation
```bash
tofu version
tfsec --version  
checkov --version
```

---

## Proxmox Provider Validation Rules

Your infrastructure uses the `bpg/proxmox` provider (v0.90.0). This skill validates:

### ✅ Required Patterns

**1. Credentials via Variables (not hardcoded)**
```hcl
# GOOD - variables used
provider "proxmox" {
  password = var.virtual_environment_password
  username = var.virtual_environment_username
}

# BAD - hardcoded credentials
provider "proxmox" {
  password = "my-secret-password"
}
```

**2. Firewall Enabled for All VMs**
```hcl
# GOOD - firewall enabled with rules
resource "proxmox_virtual_environment_vm" "example" {
  network_device {
    bridge   = "vmbr0"
    firewall = true
  }
}

resource "proxmox_virtual_environment_firewall_rules" "example" {
  rule {
    type    = "in"
    action  = "ACCEPT"
    comment = "Allow HTTPS"
    macro   = "HTTPS"
  }
}
```

**3. Resource Limits Defined**
```hcl
# GOOD - explicit resource allocation
cpu {
  cores = 2
  type  = "host"
  units = 1024
}

memory {
  dedicated = 4096
}
```

**4. QEMU Agent Enabled**
```hcl
# GOOD - agent enabled for better management
agent {
  enabled = true
}
```

**5. Secure Storage Selection**
```hcl
# GOOD - ZFS datastore for performance
disk {
  datastore_id = "local-zfs"
  interface    = "scsi0"
  size         = 100
}
```

### ❌ Common Issues to Detect

| Issue | Severity | Detection Method |
|-------|----------|------------------|
| Hardcoded passwords/tokens | Critical | tfsec/manual review |
| Missing firewall rules for exposed services | High | Manual pattern check |
| Unpinned provider versions | Medium | checkov |
| `insecure = true` without documentation | Medium | Manual review |
| World-readable sensitive files | High | checkov |

---

## Detailed Validation Checks

### Security Checks (tfsec)

**Disabled Rules** (homelab-specific, see `terraform/.tfsec.yml`):
- `GEN001` - Comment required at top of file
- `GEN002` - Terraform files should have .tf extension  
- `GEN003` - Module source should not be a git URL
- `GEN004` - Provider version should be set (we test specific versions)
- `GEN005` - Use naming conventions

**Active Checks**:
- Hardcoded credential detection
- Insecure backend configuration
- Unencrypted state files
- Overly permissive access controls

### Compliance Checks (checkov)

**Skipped Checks** (see `terraform/.checkov.yml`):
- `CKV_PROXMOX_1` - Proxmox-specific rule not applicable
- `CKV_PROXMOX_2` - Proxmox-specific rule not applicable
- `CKV_GIT_1`, `CKV_GIT_2` - Git-related checks not in scope

**Active Checks**:
- Resource configuration validation
- Network security policies
- Storage encryption
- Authentication requirements

### Syntax Validation (tofu/terraform validate)

Checks:
- Valid HCL syntax
- All resource references exist
- Variable types match usage
- Required arguments provided
- No circular dependencies

---

## Files Validated

```
terraform/azeroth/
├── provider.tf        # Proxmox provider configuration
├── variables.tf       # Variable definitions
├── homeassistant.tf   # HAOS VM configuration
├── cluster.tf         # Kubernetes cluster definition
├── pbs.tf            # PrivateBit torrent client
├── pdm.tf            # Paperless-ngx document management
└── truenas.tf        # TrueNAS storage system
```

---

## Workflow Integration

### Before Committing Changes

1. **Run validation**:
   ```bash
   ./scripts/validate.sh terraform/azeroth
   ```

2. **Review output** for:
   - ❌ Errors that must be fixed
   - ⚠️  Warnings that need justification
   - ✅ Passed checks

3. **Fix issues** or document rationale for exclusions

4. **Re-run validation** until clean

### When Adding New VM Resources

**Ask Pi**: `/skill:terraform-validation What patterns should I follow when adding a new Proxmox VM?`

**Expected guidance includes**:
- Enable firewall (`firewall = true`)
- Add firewall rules for exposed ports
- Set appropriate CPU/memory based on use case
- Use variables for all sensitive values
- Choose appropriate storage (ZFS vs local)
- Enable QEMU agent
- Consider USB passthrough requirements

### Example Interaction

**User**: "I modified homeassistant.tf to add USB passthrough"

**Pi (with this skill)**:
1. Reads `homeassistant.tf` to understand changes
2. Suggests running validation script
3. Checks for common issues:
   - Are firewall rules still appropriate?
   - Should memory be increased for USB devices?
   - Is the USB device properly specified?
4. Validates patterns match existing resources (e.g., `homeassistant.tf`)
5. Runs validation tools and reports results

---

## Customization

### Modifying Validation Rules

**To skip a tfsec rule**, add to `terraform/.tfsec.yml`:
```yaml
disable-rules:
  - YOUR_RULE_ID
```

**To skip a checkov check**, add to `terraform/.checkov.yml`:
```yaml
skip-check:
  - CKV_YOUR_CHECK_ID
```

**Always document rationale** when adding exclusions.

---

## Limitations (Static Analysis Only)

| Limitation | Impact | Workaround |
|------------|--------|------------|
| No `.tfvars` access | Cannot validate variable values | Manual review of variables |
| No Proxmox API connectivity | Cannot verify VMs exist | Check Proxmox UI separately |
| No state validation | Cannot detect drift | Run `tofu plan` in safe environment |
| No network reachability | Cannot test firewall rules | Test after deployment |

**For runtime validation**, a connected development environment with proper credentials is required. This skill validates code quality only.

---

## Validation Script Details

The `scripts/validate.sh` script:
1. Accepts optional path argument (default: `terraform/azeroth`)
2. Runs tools in sequence: tofu validate → tfsec → checkov
3. Gracefully handles missing tools with warnings
4. Returns exit code 0 for success, 1 for failures

**Usage**:
```bash
./scripts/validate.sh               # Validates terraform/azeroth
./scripts/validate.sh ./terraform   # Custom path
```

---

## Related Skills

- **ansible-validation**: For validating Ansible playbooks that manage these VMs
- **kubernetes-manifest-validation**: For validating the Kubernetes cluster defined in `cluster.tf`

---

## References

- [OpenTofu Documentation](https://opentofu.org/docs/)
- [tfsec Rules](https://www.tfsec.dev/rules/)
- [checkov Controls](https://www.checkov.io/2.Guide/What-can-checkov-do.html)
- [Proxmox Terraform Provider](https://registry.terraform.io/providers/bpg/proxmox/latest/docs)

---

**Remember**: This skill performs static analysis only. It validates code quality and catches misconfigurations but does not execute any infrastructure changes or validate actual cluster state.
