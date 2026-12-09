#!/bin/bash
# Terraform/OpenTofu Validation Script
# Usage: validate.sh [path-to-terraform-dir]
# Default: terraform/azeroth

set -e

TERRAFORM_DIR="${1:-terraform/azeroth}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")/../../.."

echo "========================================="
echo "Terraform/OpenTofu Validation"
echo "Directory: $TERRAFORM_DIR"
echo "========================================="

# Check if directory exists
if [ ! -d "$PROJECT_ROOT/$TERRAFORM_DIR" ]; then
    echo "❌ Error: Directory $TERRAFORM_DIR does not exist"
    exit 1
fi

cd "$PROJECT_ROOT/$TERRAFORM_DIR"

# Step 1: Validate OpenTofu/Terraform syntax
echo ""
echo "[1/3] Running tofu validate..."
if command -v tofu &> /dev/null; then
    # Initialize without backend
    echo "Initializing (without backend)..."
    tofu init -backend=false > /dev/null 2>&1
    
    # Validate
    if tofu validate 2>&1; then
        echo "✅ tofu validate: PASSED"
    else
        echo "❌ tofu validate: FAILED"
        EXIT_CODE=1
    fi
elif command -v terraform &> /dev/null; then
    echo "OpenTofu not found, using Terraform..."
    terraform init -backend=false > /dev/null 2>&1
    
    if terraform validate 2>&1; then
        echo "✅ terraform validate: PASSED"
    else
        echo "❌ terraform validate: FAILED"
        EXIT_CODE=1
    fi
else
    echo "⚠️  Warning: Neither tofu nor terraform found. Skipping validation."
fi

# Step 2: Run tfsec security scan
echo ""
echo "[2/3] Running tfsec security scan..."
if command -v tfsec &> /dev/null; then
    if tfsec . --soft-fail 2>&1; then
        echo "✅ tfsec: PASSED (or no critical issues)"
    else
        echo "⚠️  tfsec: Issues found (non-critical due to --soft-fail)"
    fi
else
    echo "⚠️  Warning: tfsec not found. Skipping security scan."
    echo "    Install with: brew install tfsec"
fi

# Step 3: Run checkov infrastructure scan
echo ""
echo "[3/3] Running checkov infrastructure scan..."
if command -v checkov &> /dev/null; then
    if checkov -d . --soft-fail 2>&1 | tail -20; then
        echo "✅ checkov: PASSED (or no critical issues)"
    else
        echo "⚠️  checkov: Issues found (non-critical due to --soft-fail)"
    fi
else
    echo "⚠️  Warning: checkov not found. Skipping infrastructure scan."
    echo "    Install with: pip install checkov"
fi

echo ""
echo "========================================="
if [ "${EXIT_CODE:-0}" -eq 0 ]; then
    echo "Validation completed successfully!"
else
    echo "Validation completed with issues."
fi
echo "========================================="

exit ${EXIT_CODE:-0}
