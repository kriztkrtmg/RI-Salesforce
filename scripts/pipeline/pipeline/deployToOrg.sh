#!/bin/bash
set -e

# =============================================================================
# deployToOrg.sh
# =============================================================================
# This script handles deployment of Salesforce components to a target org.
# It supports both full and partial deployments, with optional test execution.
#
# Usage:
#   ./deployToOrg.sh <org_alias> <run_tests> <deploy_all_files>
#
# Parameters:
#   org_alias        - The alias of the target org (e.g., DEVORG, QA, UAT)
#   run_tests        - Whether to run tests during deployment (true/false)
#   deploy_all_files - Whether to deploy all files or just changed ones (true/false)
#
# Examples:
#   # Deploy all files with tests to DEV org
#   ./deployToOrg.sh DEVORG true true
#
#   # Deploy only changed files without tests to QA org
#   ./deployToOrg.sh QA false false
#
# Notes:
#   - For partial deployments (deploy_all_files=false), a manifest file must exist
#     at ./manifest/changed-components.xml
#   - When run_tests=true: org alias PROD always uses RunLocalTests; other orgs use
#     RunSpecifiedTests if TESTS_TO_RUN (comma-separated) is set, else RunLocalTests.
#   - Test results are displayed in a formatted summary if tests are run
#   - Deployment failures are logged with detailed error messages
# =============================================================================

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Function for logging
log_message() {
    local color="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - $msg${NC}"
}

log() {
    log_message "$BLUE" "📝 $1"
}

success() {
    log_message "$GREEN" "✅ $1"
}

warning() {
    log_message "$YELLOW" "⚠️  $1"
}

error() {
    log_message "$RED" "❌ $1"
}

# Function to print test summary
print_summary() {
    local summary_file="$1"
    if [ -f "$summary_file" ]; then
        log "Test Summary:"
        jq -r '
            "Tests Ran: " + ((.numTestsRun // 0) | tostring) +
            "\nFailures: " + ((.numFailures // 0) | tostring) +
            "\nTotal Time: " + ((.totalTime // 0) | tostring) + "s"
        ' "$summary_file"
    fi
}

# Function to print test failures
print_failures() {
    local result_file="$1"
    local org_alias="$2"
    
    error "Test failures in $org_alias:"
    print_separator "$RED"
    
    jq -r '
        .result.details.runTestResult.failures[]? |
        "🧪 Test Method: " + .methodName + "\n" +
        "📦 Class: \033[1;33m" + .name + "\033[0m\n" +
        "💬 Message: " + .message + "\n" +
        (if .stackTrace then "📄 Stack Trace: " + .stackTrace else "" end) + "\n"
    ' "$result_file" 2>/dev/null || true
    
    # Print code coverage failures if any
    local coverage_warnings
    coverage_warnings=$(jq -r '
        .result.details.runTestResult.codeCoverageWarnings[] | 
        select(.coveredPercent < 75) | 
        "⚠️  Low coverage: " + .name + " (" + .coveredPercent + "%)"
    ' "$result_file" 2>/dev/null || true)
    
    if [ -n "$coverage_warnings" ]; then
        log "Coverage Warnings:"
        print_separator "$YELLOW"
        echo "$coverage_warnings"
        print_separator "$YELLOW"
    fi    
}

# Function to print component failures
print_component_status() {
    local result_file="$1"
    local org_alias="$2"
    
    # Check if there are any component failures
    local has_failures
    has_failures=$(jq -r '.result.details.componentFailures | length > 0' "$result_file" 2>/dev/null || echo "false")
    
    if [ "$has_failures" = "true" ]; then
        error "Component failures in $org_alias:"
        print_separator "$RED"
        jq -r '
            .result.details.componentFailures[]? |
            "🧩 Component: \033[1;33m" + .fullName + "\033[0m\n" +
            "🔤 Type: " + .componentType + "\n" +
            "💬 Problem: " + .problem + "\n" +
            (if .lineNumber and .columnNumber then "📄 Location: Line " + (.lineNumber|tostring) + ", Column " + (.columnNumber|tostring)
             elif .lineNumber then "📄 Location: Line " + (.lineNumber|tostring)
             elif .columnNumber then "📄 Location: Column " + (.columnNumber|tostring)
             else "" end) + "\n"
        ' "$result_file" 2>/dev/null || true
    else
        success "Deployment Summary:"
        print_separator "$GREEN"
        jq -r '
            "✅ Components Deployed: " + ((.result.numberComponentsDeployed // 0) | tostring) + "/" + ((.result.numberComponentsTotal // 0) | tostring) +
            "\n📁 Total Files: " + ((.result.numberFiles // 0) | tostring) +
            "\n⏱️ Total Time: " +
              (if .result.totalTime then
                  ((.result.totalTime / 60 | floor) | tostring) + "m " +
                  ((.result.totalTime % 60) | tostring) + "s"
               else
                  "0s"
               end)
        ' "$result_file" 2>/dev/null || true
    fi
}

# Function to validate JSON and get deployment status
validate_deployment_output() {
    local output_file="$1"
    if jq empty "$output_file" 2>/dev/null; then
        jq -r '.status' "$output_file"
    else
        error "Invalid deployment output received"
        cat "$output_file"
        exit 1
    fi
}

# Function to print section separator
print_separator() {
    log_message "$1" "=============================================="
}

# Check required parameters
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ]; then
    error "Usage: $0 <org_alias> <run_tests> <deploy_all_files>"
    exit 1
fi

ORG_ALIAS=$1
RUN_TESTS=$2
DEPLOY_ALL_FILES=$3

# Create temp files for output
DEPLOY_OUTPUT=$(mktemp) || { error "Failed to create temporary file"; exit 1; }
TEST_RESULT=$(mktemp) || { error "Failed to create temporary file"; exit 1; }
TEST_SUMMARY=$(mktemp) || { error "Failed to create temporary file"; exit 1; }

# Cleanup temp files on exit
trap 'rm -f "$DEPLOY_OUTPUT" "$TEST_RESULT" "$TEST_SUMMARY"' EXIT

log "Starting deployment to $ORG_ALIAS org..."

# Production only: always RunLocalTests. Other orgs: RunSpecifiedTests when TESTS_TO_RUN is set
# (one --tests per class); otherwise RunLocalTests.
DEPLOY_TEST_ARGS=()
if [ "$RUN_TESTS" = "true" ] && [ "$ORG_ALIAS" != "DEVORG" ]; then
    if [ "$ORG_ALIAS" = "PROD" ]; then
        log "Running all local tests (RunLocalTests — production)"
        DEPLOY_TEST_ARGS=(-l RunLocalTests)
    elif [ -n "$TESTS_TO_RUN" ]; then
        log "Running specified tests (RunSpecifiedTests, one --tests per class)"
        DEPLOY_TEST_ARGS=(-l RunSpecifiedTests)
        IFS=',' read -ra _test_names <<< "$TESTS_TO_RUN"
        for _n in "${_test_names[@]}"; do
            _n="${_n#"${_n%%[![:space:]]*}"}"
            _n="${_n%"${_n##*[![:space:]]}"}"
            [ -z "$_n" ] && continue
            DEPLOY_TEST_ARGS+=(--tests "$_n")
        done
    else
        log "Running all local tests during deployment (RunLocalTests)"
        DEPLOY_TEST_ARGS=(-l RunLocalTests)
    fi
fi

# Deploy based on flags
DEPLOY_SUCCESS=false

if [ "$DEPLOY_ALL_FILES" = "true" ]; then
    log "Deploying all files to $ORG_ALIAS..."
    
    # Run deployment and capture output
    sf project deploy start --target-org "$ORG_ALIAS" -d "force-app/main" --ignore-conflicts "${DEPLOY_TEST_ARGS[@]}" -w 180 --concise --json > "$DEPLOY_OUTPUT" 2>&1
    
    DEPLOY_SUCCESS=$(validate_deployment_output "$DEPLOY_OUTPUT")
    
elif [ -f "./manifest/changed-components.xml" ]; then
    log "Deploying changed components to $ORG_ALIAS..."
    
    # Run deployment and capture output, filtering out warning messages
    sf project deploy start --target-org "$ORG_ALIAS" --manifest ./manifest/changed-components.xml --ignore-conflicts "${DEPLOY_TEST_ARGS[@]}" -w 180 --concise --json 2>&1 | grep -v "Warning:" > "$DEPLOY_OUTPUT"
    
    DEPLOY_SUCCESS=$(validate_deployment_output "$DEPLOY_OUTPUT")
    
else
    warning "For partial deployment, a manifest file is expected but not found. Exiting..."
    exit 0
fi

# Process deployment results
if [ "$DEPLOY_SUCCESS" -eq 0 ]; then
    # Success
    print_separator "$GREEN"
    print_component_status "$DEPLOY_OUTPUT" "$ORG_ALIAS"    
    print_separator "$GREEN"
    
    if [ "$RUN_TESTS" = "true" ]; then
        # Extract test results from deployment output
        jq '.result.details.runTestResult' "$DEPLOY_OUTPUT" > "$TEST_SUMMARY" 2>/dev/null || true
        print_separator "$GREEN"
        print_summary "$TEST_SUMMARY"
        print_separator "$GREEN"
    fi    
else
    # Failure
    print_separator "$RED"
    error "Deployment failed in $ORG_ALIAS"
    print_separator "$RED"
    
    # Print component failures if any
    print_separator "$RED"
    print_component_status "$DEPLOY_OUTPUT" "$ORG_ALIAS"
    print_separator "$RED"
    
    # Print test failures if present
    if [ "$RUN_TESTS" = "true" ]; then
        print_separator "$RED"
        print_failures "$DEPLOY_OUTPUT" "$ORG_ALIAS"
        print_separator "$RED"
    fi
    exit 1
fi