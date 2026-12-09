#!/bin/bash
# Ansible Validation Script
# Usage: validate.sh [path-to-playbook-dir]
# Default: ansible/playbooks

set -e

ANSIBLE_DIR="${1:-ansible/playbooks}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")/../../.."

echo "========================================="
echo "Ansible Playbook Validation"
echo "Directory: $ANSIBLE_DIR"
echo "========================================="

# Check if directory exists
if [ ! -d "$PROJECT_ROOT/$ANSIBLE_DIR" ]; then
    echo "❌ Error: Directory $ANSIBLE_DIR does not exist"
    exit 1
fi

cd "$PROJECT_ROOT/$ANSIBLE_DIR"

EXIT_CODE=0

# Step 1: Syntax check for all playbooks
echo ""
echo "[1/2] Running ansible-playbook --syntax-check..."
PLAYBOOK_FILES=$(find . -maxdepth 2 -name "*.yaml" -path "*/playbooks/*" -o -name "*.yml" -path "*/playbooks/*" | grep -v ".ansible-lint")

if command -v ansible-playbook &> /dev/null; then
    for playbook in $(find . -maxdepth 1 -name "*.yaml" ! -name ".ansible-lint.yml"); do
        echo "Checking: $playbook"
        if ansible-playbook --syntax-check "$playbook" > /dev/null 2>&1; then
            echo "  ✅ Syntax check passed"
        else
            echo "  ❌ Syntax check failed for $playbook"
            EXIT_CODE=1
        fi
    done
else
    echo "⚠️  Warning: ansible-playbook not found. Skipping syntax check."
    echo "    Install with: pip install ansible"
fi

# Step 2: Run ansible-lint
echo ""
echo "[2/2] Running ansible-lint..."
if command -v ansible-lint &> /dev/null; then
    if [ -f ".ansible-lint.yml" ]; then
        echo "Using custom configuration: .ansible-lint.yml"
        
        # Run with custom config
        if ansible-lint -c .ansible-lint.yml --profile production 2>&1 | tee /tmp/ansible-lint-output.txt; then
            echo "✅ ansible-lint: PASSED"
        else
            echo "⚠️  ansible-lint: Issues found (see output above)"
            # Don't set EXIT_CODE - lint warnings are informational in validation mode
        fi
    else
        echo "⚠️  No .ansible-lint.yml found, using defaults..."
        if ansible-lint --profile production 2>&1; then
            echo "✅ ansible-lint: PASSED"
        else
            echo "⚠️  ansible-lint: Issues found"
        fi
    fi
else
    echo "⚠️  Warning: ansible-lint not found. Skipping linting."
    echo "    Install with: pip install ansible-lint"
fi

echo ""
echo "========================================="
if [ "$EXIT_CODE" -eq 0 ]; then
    echo "Validation completed successfully!"
else
    echo "Validation completed with syntax errors."
fi
echo "========================================="

exit $EXIT_CODE
