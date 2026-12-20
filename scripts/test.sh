#!/bin/bash
# Unified Test Runner for IaC Repository
# Usage: scripts/test.sh [tofu|ansible|k8s|all]
# Default: runs all validations

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Track overall exit status
OVERALL_EXIT=0

print_header() {
    echo ""
    echo "========================================="
    echo "$1"
    echo "========================================="
}

print_success() {
    echo -e "${GREEN}✅ PASSED${NC}: $1"
}

print_failure() {
    echo -e "${RED}❌ FAILED${NC}: $1"
    OVERALL_EXIT=1
}

print_warning() {
    echo -e "${YELLOW}⚠️  WARNING${NC}: $1"
}

run_tofu_tests() {
    print_header "OpenTofu/Terraform Validation"
    
    if [ ! -d "$PROJECT_ROOT/.agents/skills/terraform-validation/scripts" ]; then
        print_failure "Terraform validation skill not found"
        return 1
    fi
    
    echo "Running terraform-validation scripts..."
    echo ""
    
    if bash "$PROJECT_ROOT/.agents/skills/terraform-validation/scripts/validate.sh" "terraform/azeroth"; then
        print_success "tofu"
        return 0
    else
        print_failure "tofu"
        return 1
    fi
}

run_ansible_tests() {
    print_header "Ansible Validation"
    
    if [ ! -d "$PROJECT_ROOT/.agents/skills/ansible-validation/scripts" ]; then
        print_failure "Ansible validation skill not found"
        return 1
    fi
    
    echo "Running ansible-validation scripts..."
    echo ""
    
    if bash "$PROJECT_ROOT/.agents/skills/ansible-validation/scripts/validate.sh" "ansible/playbooks"; then
        print_success "ansible"
        return 0
    else
        print_failure "ansible"
        return 1
    fi
}

run_k8s_tests() {
    print_header "Kubernetes Manifest Validation"
    
    if [ ! -d "$PROJECT_ROOT/.agents/skills/kubernetes-manifest-validation/scripts" ]; then
        print_failure "Kubernetes validation skill not found"
        return 1
    fi
    
    echo "Running kubernetes-manifest-validation scripts..."
    echo ""
    
    if bash "$PROJECT_ROOT/.agents/skills/kubernetes-manifest-validation/scripts/validate.sh"; then
        print_success "k8s"
        return 0
    else
        print_failure "k8s"
        return 1
    fi
}

print_summary() {
    print_header "Test Summary"
    
    if [ $OVERALL_EXIT -eq 0 ]; then
        echo -e "${GREEN}All tests passed!${NC}"
    else
        echo -e "${RED}Some tests failed. See above for details.${NC}"
    fi
}

show_usage() {
    echo "Usage: $(basename "$0") [tofu|ansible|k8s|all]"
    echo ""
    echo "Arguments:"
    echo "  tofu    - Run OpenTofu/Terraform validation only"
    echo "  ansible - Run Ansible playbook validation only"
    echo "  k8s     - Run Kubernetes manifest validation only"
    echo "  all     - Run all validations (default)"
    echo ""
    echo "Examples:"
    echo "  $(basename "$0")              # Run all tests"
    echo "  $(basename "$0") tofu         # Run only terraform tests"
    echo "  $(basename "$0") ansible      # Run only ansible tests"
    echo "  $(basename "$0") k8s          # Run only k8s tests"
}

# Main execution
main() {
    local test_type="${1:-all}"
    
    print_header "IaC Repository Test Suite"
    echo "Project root: $PROJECT_ROOT"
    echo "Test mode: $test_type"
    
    case "$test_type" in
        tofu)
            run_tofu_tests || true
            ;;
        ansible)
            run_ansible_tests || true
            ;;
        k8s)
            run_k8s_tests || true
            ;;
        all)
            run_tofu_tests || true
            run_ansible_tests || true
            run_k8s_tests || true
            ;;
        *)
            echo -e "${RED}Unknown test type: $test_type${NC}"
            show_usage
            exit 1
            ;;
    esac
    
    print_summary
    exit $OVERALL_EXIT
}

# Only run main if this script is executed (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
