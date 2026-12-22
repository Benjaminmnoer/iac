# Test Scripts

This directory contains the unified test runner for validating infrastructure-as-code in this repository.

## Usage

### Run All Tests
```bash
./scripts/test.sh
# or
./scripts/test.sh all
```

### Run Specific Validation Type

#### OpenTofu/Terraform Validation
```bash
./scripts/test.sh tofu
```
Validates:
- HCL syntax and structure (`tofu validate`)
- Security issues (`tfsec`)
- Infrastructure compliance (`checkov`)

#### Ansible Playbook Validation
```bash
./scripts/test.sh ansible
```
Validates:
- YAML syntax and playbook structure (`ansible-playbook --syntax-check`)
- Best practices and style (`ansible-lint`)

#### Kubernetes Manifest Validation
```bash
./scripts/test.sh k8s
```
Validates:
- YAML syntax for all manifests
- SOPS encryption in secrets
- HelmRelease patterns
- HTTPRoute configurations

## Exit Codes

- `0` - All tests passed
- `1` - One or more tests failed

## Output Format

Each test type produces:
- Clear pass/fail indicators (✅/❌)
- Detailed output from underlying validation tools
- Summary of results at the end

Example output:
```
=========================================
IaC Repository Test Suite
=========================================

=========================================
OpenTofu/Terraform Validation
=========================================
[1/3] Running tofu validate...
✅ tofu validate: PASSED
...

=========================================
Test Summary
=========================================
All tests passed!
```

## Integration with CI/CD

These scripts are designed to be called from any CI/CD pipeline:

### GitHub Actions Example
```yaml
- name: Run validation tests
  run: ./scripts/test.sh all
```

### GitLab CI Example
```yaml
validate:
  script:
    - ./scripts/test.sh all
```

## Prerequisites

The underlying validation tools must be installed:

### For OpenTofu/Terraform Tests
```bash
# Install OpenTofu or Terraform
brew install opentofu  # macOS
# or
apt install terraform  # Linux

# Install security scanners
brew install tfsec
pip install checkov
```

### For Ansible Tests
```bash
pip install ansible ansible-lint
```

### For Kubernetes Tests
```bash
# Optional - for kubectl dry-run validation
kubectl version --client
```

## Underlying Validation Skills

This test runner wraps the following validation skills:

- `.agents/skills/terraform-validation/scripts/validate.sh`
- `.agents/skills/ansible-validation/scripts/validate.sh`
- `.agents/skills/kubernetes-manifest-validation/scripts/validate.sh`

See each skill's documentation for detailed validation rules and configuration.

## Troubleshooting

### "Command not found" errors
Install the required tools as listed in Prerequisites section.

### Permission denied
Make sure scripts are executable:
```bash
chmod +x scripts/test.sh
```

### Tests fail but code looks correct
Check the detailed output from each validation tool for specific issues. Some warnings may be acceptable depending on context - review `AGENTS.md` for validation requirements.

## Development

When adding new validation types:
1. Create validation skill in `.agents/skills/`
2. Add corresponding function in `test.sh`
3. Update usage help and README
4. Test with `./scripts/test.sh <new-type>`
