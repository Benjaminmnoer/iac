#!/bin/bash
# Kubernetes Manifest Validation Script
# Usage: validate.sh [path-to-apps-dir]
# Default: apps

set -e

APPS_DIR="${1:-apps}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")/../../.."

echo "========================================="
echo "Kubernetes Manifest Validation"
echo "Directory: $APPS_DIR"
echo "========================================="

# Check if directory exists
if [ ! -d "$PROJECT_ROOT/$APPS_DIR" ]; then
    echo "❌ Error: Directory $APPS_DIR does not exist"
    exit 1
fi

cd "$PROJECT_ROOT/$APPS_DIR"

EXIT_CODE=0
WARNING_COUNT=0

# Step 1: YAML Syntax Validation
echo ""
echo "[1/5] Validating YAML syntax..."
if command -v yq &> /dev/null; then
    for file in $(find . -name "*.yaml" -o -name "*.yml" | grep -v ".git"); do
        if ! yq eval '.' "$file" > /dev/null 2>&1; then
            echo "  ❌ Invalid YAML: $file"
            EXIT_CODE=1
        fi
    done
    echo "  ✅ All YAML files are syntactically valid"
elif command -v python3 &> /dev/null; then
    # Fallback to Python YAML parser
    for file in $(find . -name "*.yaml" -o -name "*.yml" | grep -v ".git"); do
        if ! python3 -c "import yaml; yaml.safe_load(open('$file'))" 2>/dev/null; then
            echo "  ❌ Invalid YAML: $file"
            EXIT_CODE=1
        fi
    done
    echo "  ✅ All YAML files are syntactically valid"
else
    echo "  ⚠️  Warning: No YAML parser found (yq or python3 yaml)"
fi

# Step 2: Check for SOPS encryption in secret files
echo ""
echo "[2/5] Checking SOPS encryption in secrets..."
SECRET_FILES=$(find . -name "*-secret.yaml" -o -name "*credentials*.yaml")

if [ -n "$SECRET_FILES" ]; then
    echo "Checking encrypted secrets:"
    for file in $SECRET_FILES; do
        # Check for SOPS marker
        if grep -q "^# sops:" "$file" 2>/dev/null; then
            # Check for encrypted values
            if grep -q "ENC\[AES256_GCM" "$file" 2>/dev/null; then
                echo "  ✅ $file: SOPS encrypted"
            else
                echo "  ⚠️  $file: Has SOPS marker but no encrypted values visible"
                WARNING_COUNT=$((WARNING_COUNT + 1))
            fi
        else
            # Check for plaintext secrets (common patterns)
            if grep -iE "(password|secret|token):\s*[^E]" "$file" | grep -v "existingSecret" > /dev/null 2>&1; then
                echo "  ❌ $file: May contain unencrypted secrets"
                WARNING_COUNT=$((WARNING_COUNT + 1))
            else
                echo "  ⚠️  $file: No SOPS marker found, manual review recommended"
                WARNING_COUNT=$((WARNING_COUNT + 1))
            fi
        fi
    done
else
    echo "  ℹ️  No secret files found"
fi

# Step 3: Check HelmRelease version pinning
echo ""
echo "[3/5] Checking HelmRelease version pinning..."
HELRELEASE_FILES=$(find . -name "release.yaml" 2>/dev/null)

if [ -n "$HELRELEASE_FILES" ]; then
    for file in $HELRELEASE_FILES; do
        # Extract chart version
        VERSION=$(yq eval '.spec.chart.spec.version' "$file" 2>/dev/null || echo "")
        
        if [ -z "$VERSION" ] || [ "$VERSION" = "null" ]; then
            echo "  ⚠️  $(basename $(dirname $file)): No chart version specified"
            WARNING_COUNT=$((WARNING_COUNT + 1))
        elif [[ "$VERSION" =~ ^(latest|master|main)$ ]]; then
            echo "  ❌ $(basename $(dirname $file)): Floating version '$VERSION' - should be pinned"
            EXIT_CODE=1
        else
            echo "  ✅ $(basename $(dirname $file)): Chart version pinned to $VERSION"
        fi
    done
else
    echo "  ℹ️  No HelmRelease files found"
fi

# Step 4: Check for resource limits in Helm values
echo ""
echo "[4/5] Checking for resource limits..."
for file in $HELRELEASE_FILES; do
    APP_NAME=$(basename $(dirname $file))
    
    # Check if resources key exists in values
    if yq eval '.spec.values' "$file" 2>/dev/null | grep -q "resources:"; then
        echo "  ✅ $APP_NAME: Resources defined"
    else
        echo "  ⚠️  $APP_NAME: No resource limits found (check Helm chart defaults)"
        WARNING_COUNT=$((WARNING_COUNT + 1))
    fi
done

# Step 5: Check HTTPRoute configuration
echo ""
echo "[5/5] Checking HTTPRoute configurations..."
HTTPROUTE_FILES=$(find . -name "httproute.yaml" 2>/dev/null)

if [ -n "$HTTPROUTE_FILES" ]; then
    for file in $HTTPROUTE_FILES; do
        APP_NAME=$(basename $(dirname $file))
        
        # Check for parentRefs
        if yq eval '.spec.parentRefs' "$file" 2>/dev/null | grep -q "name:"; then
            GATEWAY=$(yq eval '.spec.parentRefs[0].name' "$file" 2>/dev/null)
            echo "  ✅ $APP_NAME: Routes to gateway '$GATEWAY'"
        else
            echo "  ❌ $APP_NAME: Missing parentRefs in HTTPRoute"
            EXIT_CODE=1
        fi
        
        # Check for hostnames
        if yq eval '.spec.hostnames' "$file" 2>/dev/null | grep -q "\.dk\|\.local"; then
            echo "    ℹ️  Hostname configured"
        else
            echo "    ⚠️  No hostname found in HTTPRoute"
        fi
    done
else
    echo "  ℹ️  No HTTPRoute files found"
fi

# Summary
echo ""
echo "========================================="
if [ "$EXIT_CODE" -eq 0 ] && [ "$WARNING_COUNT" -eq 0 ]; then
    echo "✅ Validation completed successfully!"
elif [ "$EXIT_CODE" -eq 0 ]; then
    echo "⚠️  Validation passed with $WARNING_COUNT warnings"
else
    echo "❌ Validation failed with errors"
fi
echo "========================================="

exit $EXIT_CODE
