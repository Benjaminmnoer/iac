---
name: ansible-validation
description: Validate Ansible playbooks using ansible-playbook --syntax-check and ansible-lint for configuration issues, security concerns, and best practices. Use when reviewing or modifying .yaml playbook files.
---

# Ansible Validation Skill

This skill performs static analysis on Ansible playbooks to catch syntax errors, security misconfigurations, and deviations from best practices before execution. **Static analysis only** - no playbooks are executed.

## Quick Start

### In Pi Chat
```
/skill:ansible-validation validate all playbooks
/skill:ansible-validation check enable-gpupassthrough.yaml for issues
```

### Manual Execution
```bash
cd .agents/skills/ansible-validation
./scripts/validate.sh ansible/playbooks
```

## Validation Tools

This skill runs two validation tools:

### 1. Syntax Checking
Validates YAML syntax and Ansible structure.

```bash
ansible-playbook playbook.yaml --syntax-check
```

**What it catches**:
- Invalid YAML syntax
- Unknown modules or invalid parameters
- Missing required task arguments
- Invalid variable references

### 2. ansible-lint Static Analysis
Detects configuration issues, style violations, and security concerns.

```bash
cd ansible/playbooks && ansible-lint -c .ansible-lint.yml --profile production
```

**Configuration**: `ansible/playbooks/.ansible-lint.yml` defines skipped rules for homelab context.

**What it catches**:
- Non-idempotent tasks
- Hardcoded secrets
- Poor role organization
- Missing error handling
- Security misconfigurations

---

## Installation Requirements

### Tools Needed
```bash
pip install ansible ansible-lint
```

### Verify Installation
```bash
ansible --version
ansible-lint --version
```

---

## Validation Rules

### Skipped Rules (Homelab-Specific)

See `ansible/playbooks/.ansible-lint.yml` for current configuration:

```yaml
skip_list:
  - yaml[line-length]           # Line length warnings not critical
  - name[missing]              # Task names sometimes optional in simple playbooks
  - name[template]             # Template markers in names acceptable
  - no-changed-when            # changed_when not always required
  - command-instead-of-shell   # shell commands sometimes necessary for Proxmox
  - internal-error             # Internal ansible-lint errors
```

**Rationale**: These rules are skipped to reduce noise while still catching critical issues. The `production` profile enables strict mode for other checks.

---

## Proxmox Playbook Patterns

Your playbooks manage Proxmox VMs. This skill validates patterns in:

### Playbooks Validated
```
ansible/playbooks/
├── start-proxmox-vm.yaml          # Starting VMs
├── shutdown-proxmox-vm.yaml       # Graceful shutdown
├── get-vm-status.yaml            # Status checking
├── install-qemu-guest-agent.yaml # Agent installation
├── enable-gpupassthrough.yaml    # GPU passthrough config
├── update-system.yaml            # System updates
└── install-qemu-guest-agent.yaml # Guest agent
```

### Roles Validated
```
ansible/playbooks/roles/
├── update_apt/      # Debian/Ubuntu updates
└── update_pacman/   # Arch Linux updates
```

---

## Required Patterns (Validated)

### ✅ 1. Variables Over Hardcoded Values

```yaml
# GOOD - variables used
- name: Start VM
  community.general.proxmox_vm_info:
    api_user: "{{ proxmox_api_user }}"
    api_password: "{{ proxmox_api_password }}"
    api_host: "{{ proxmox_api_host }}"
    name: "{{ vm_name }}"

# BAD - hardcoded values
- name: Start VM
  community.general.proxmox_vm_info:
    api_user: "user@realm"
    api_password: "secret-password"  # SECURITY ISSUE
    api_host: "proxmox.home.lan"
```

### ✅ 2. Idempotent Tasks

```yaml
# GOOD - conditional execution
- name: Start VM if not running
  community.general.proxmox_vm_qemu:
    name: "{{ vm_name }}"
    state: started
  when: vm_status != 'running'

# BAD - runs every time (non-idempotent)
- name: Restart service
  command: systemctl restart nginx  # Runs always, not idempotent
```

### ✅ 3. Proper Error Handling

```yaml
# GOOD - block/rescue pattern
- block:
  - name: Update package cache
    apt:
      update_cache: yes
  
  - name: Perform upgrade
    apt:
      upgrade: dist
  
  rescue:
  - name: Notify on failure
    debug:
      msg: "Update failed, check logs"

# BAD - no error handling
- name: Update system
  apt:
    upgrade: dist
    update_cache: yes
```

### ✅ 4. Handler Usage for Service Changes

```yaml
# GOOD - handler notified only on change
- name: Configure nginx
  template:
    src: nginx.conf.j2
    dest: /etc/nginx/nginx.conf
  notify: restart nginx

handlers:
  - name: restart nginx
    service:
      name: nginx
      state: restarted

# BAD - service task in main tasks
- name: Restart nginx
  service:
    name: nginx
    state: restarted  # Runs every time
```

### ✅ 5. Proper File Permissions

```yaml
# GOOD - restricted permissions for sensitive files
- name: Deploy configuration
  template:
    src: config.j2
    dest: /etc/service/config.conf
    owner: root
    group: service-user
    mode: '0640'  # Restricted

# BAD - world-readable secrets
- name: Deploy credentials
  template:
    src: creds.j2
    dest: /etc/service/creds.conf
    mode: '0644'  # Too permissive
```

---

## Detailed Validation Checks

### Security Checks

| Issue | Severity | Detection Method |
|-------|----------|------------------|
| Hardcoded passwords/tokens | Critical | Pattern matching in playbooks |
| World-readable sensitive files (mode: '0644') | High | mode parameter inspection |
| Unnecessary `become: yes` | Medium | Privilege escalation review |
| Insecure package sources | Medium | Repository URL validation |

### Configuration Checks

| Issue | Severity | Detection Method |
|-------|----------|------------------|
| Non-idempotent command tasks | High | ansible-lint rule |
| Missing error handling for critical ops | Medium | Pattern review |
| Untested shell commands without quoting | Medium | ansible-lint |
| Hardcoded hostnames/IPs | Low | Variable usage check |

### Style & Best Practice Checks

Enforced by ansible-lint production profile:
- Task names required (mostly)
- Specific modules preferred over command/shell
- Proper variable naming conventions
- Role organization standards

---

## Workflow Integration

### Before Committing Changes

1. **Run validation**:
   ```bash
   ./scripts/validate.sh ansible/playbooks
   ```

2. **Review output** for:
   - ❌ Syntax errors (must fix)
   - ⚠️  Lint warnings (review and justify)
   - ✅ Passed checks

3. **Fix issues** or document rationale

4. **Re-run validation** until clean

### When Creating New Playbooks

**Ask Pi**: `/skill:ansible-validation What patterns should I follow when creating a new Proxmox management playbook?`

**Expected guidance includes**:
- Use variables for all Proxmox credentials
- Ensure idempotent operations with proper conditionals
- Add error handling for network-dependent tasks
- Use handlers for service restarts
- Set appropriate file permissions
- Follow existing role structure

### Example Interaction

**User**: "I want to create a playbook to configure firewall rules on VMs"

**Pi (with this skill)**:
1. Explains Ansible patterns for configuration management
2. Recommends using proper modules (`proxmox_firewall` if available)
3. Suggests role structure if complex
4. Reminds about idempotency and error handling
5. Points to existing playbooks as examples
6. Suggests running validation after creation

---

## Common Issues Examples

### ❌ Hardcoded Credentials (CRITICAL)

```yaml
- name: Connect to Proxmox
  community.general.proxmox_vm_qemu:
    api_user: "root@pam"
    api_password: "MySecretPassword123"  # CRITICAL SECURITY ISSUE
    api_host: "proxmox.local"
```

**Fix**: Use variables from `group_vars` or Ansible Vault.

### ❌ Non-Idempotent Operations

```yaml
- name: Update system packages
  shell: apt-get update && apt-get upgrade -y  # Runs every time
```

**Fix**: Use proper modules with idempotency:
```yaml
- name: Update package cache
  apt:
    update_cache: yes
    cache_valid_time: 3600

- name: Upgrade packages
  apt:
    upgrade: dist
    autoremove: yes
```

### ❌ Missing Error Handling

```yaml
- name: Shutdown VM
  community.general.proxmox_vm_qemu:
    name: "{{ vm_name }}"
    state: stopped
  # What if this fails? No error handling.
```

**Fix**: Add block/rescue:
```yaml
- block:
  - name: Shutdown VM
    community.general.proxmox_vm_qemu:
      name: "{{ vm_name }}"
      state: stopped
  
  rescue:
  - name: Force shutdown if graceful failed
    community.general.proxmox_vm_qemu:
      name: "{{ vm_name }}"
      state: stopped
      force: yes
```

---

## Inventory Validation

The skill also validates `ansible/production/inventory.yaml`:

**Checks**:
- Host variables don't contain secrets (use Ansible Vault)
- Group variables are environment-specific
- Proper organization of hosts by function/location

---

## Customization

### Modifying Lint Rules

Edit `ansible/playbooks/.ansible-lint.yml`:

```yaml
# To skip additional rules:
skip_list:
  - your-rule-id

# To enable stricter profile:
profile: production  # or: basic, moderate, strict
```

**Always document rationale** when modifying rules.

---

## Validation Script Details

The `scripts/validate.sh` script:
1. Accepts optional path argument (default: `ansible/playbooks`)
2. Runs syntax check on all playbooks
3. Runs ansible-lint with production profile and custom config
4. Gracefully handles missing tools
5. Returns exit code based on syntax errors only (lint warnings don't block)

**Usage**:
```bash
./scripts/validate.sh              # Validates ansible/playbooks
./scripts/validate.sh ./playbooks  # Custom path
```

---

## Limitations (Static Analysis Only)

| Limitation | Impact | Workaround |
|------------|--------|------------|
| No Proxmox connectivity | Cannot verify VMs exist | Check Proxmox UI separately |
| No fact gathering | Cannot validate dynamic content | Test on actual systems |
| No playbook execution | Cannot verify runtime behavior | Use molecule/test kitchen for testing |
| Ansible Vault files not decrypted | Cannot validate vault contents | Trust vault management process |

**For runtime validation**, target systems must be accessible with proper SSH credentials and inventory configuration. This skill validates playbook quality only.

---

## Related Skills

- **terraform-validation**: For validating Terraform code that provisions VMs managed by these playbooks
- **kubernetes-manifest-validation**: For validating cluster configurations if managing K8s nodes

---

## References

- [Ansible Documentation](https://docs.ansible.com/)
- [ansible-lint Rules](https://ansible-lint.readthedocs.io/)
- [Ansible Best Practices](https://docs.ansible.com/ansible/latest/dev_guide/style_guide.html)
- [Proxmox Modules](https://docs.ansible.com/ansible/latest/collections/community/general/proxmox_vm_qemu_module.html)

---

**Remember**: This skill performs static analysis only. It validates playbook quality and catches misconfigurations but does not execute playbooks or validate actual system state.
