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
        echo "=============================================="
        jq -r '
            "Outcome: " + .outcome,
            "Tests Ran: " + (.testsRan | tostring),
            "Passing: " + (.passing | tostring),
            "Failing: " + (.failing | tostring),
            "Skipped: " + (.skipped | tostring),
            "Pass Rate: " + (.passRate | tostring) + "%",
            "Fail Rate: " + (.failRate | tostring) + "%",
            "Test Start Time: " + .testStartTime,
            "Test Execution Time: " + .testExecutionTime,
            "Test Total Time: " + .testTotalTime,
            "Command Time: " + .commandTime
        ' "$summary_file"
        echo "=============================================="
    fi
}

# Function to print test failures
print_failures() {
    local result_file="$1"
    local org_alias="$2"
    
    error "Test failures in $org_alias:"
    echo "=============================================="
    
    # Print failed tests
    jq -r '.result.tests[] | select(.Outcome == "Fail") | 
        "❌ " + .FullName + "\n   └─ " + .Message + 
        (if .StackTrace then "\n   └─ Stack: " + .StackTrace else "" end)' "$result_file" 2>/dev/null || true
    
    # Print code coverage failures if any
    local coverage_warnings
    coverage_warnings=$(jq -r '.result.coverage.coverage[] | select(.coveredPercent < 75) | 
        "⚠️  Low coverage: " + .name + " (" + (.coveredPercent | tostring) + "%)"' "$result_file" 2>/dev/null || true)
    
    if [ -n "$coverage_warnings" ]; then
        echo ""
        echo "Coverage Warnings:"
        echo "$coverage_warnings"
    fi
    
    echo "=============================================="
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
DEPLOY_OUTPUT=$(mktemp)
TEST_RESULT=$(mktemp)
TEST_SUMMARY=$(mktemp)

# Cleanup temp files on exit
trap 'rm -f "$DEPLOY_OUTPUT" "$TEST_RESULT" "$TEST_SUMMARY"' EXIT

log "Starting deployment to $ORG_ALIAS org..."

# Set test flag if needed
TEST_FLAG=""
if [ "$RUN_TESTS" = "true" ]; then
    log "Tests will be run during deployment"
    TEST_FLAG="-l RunLocalTests"
fi

# Deploy based on flags
DEPLOY_SUCCESS=false

if [ "$DEPLOY_ALL_FILES" = "true" ]; then
    log "Deploying all files to $ORG_ALIAS..."
    
    # Run deployment and capture output
    sf project deploy start --target-org "$ORG_ALIAS" -d "force-app/main" --ignore-conflicts $TEST_FLAG -w 60 --concise --json > "$DEPLOY_OUTPUT" 2>&1

    # Parse the actual deployment result from the JSON
    DEPLOY_SUCCESS=$(jq -r '.result.deployResult.success // false' "$DEPLOY_OUTPUT")
    
elif [ -f "./manifest/changed-components.xml" ]; then
    log "Deploying changed components to $ORG_ALIAS..."
    
    # Run deployment and capture output
    sf project deploy start --target-org "$ORG_ALIAS" --manifest ./manifest/changed-components.xml --ignore-conflicts $TEST_FLAG -w 60 --concise --json > "$DEPLOY_OUTPUT" 2>&1

    # Parse the actual deployment result from the JSON
    DEPLOY_SUCCESS=$(jq -r '.result.deployResult.success // false' "$DEPLOY_OUTPUT")
    
else
    warning "For partial deployment, a manifest file is expected but not found. Exiting..."
    exit 0
fi

# Process deployment results
if [ "$DEPLOY_SUCCESS" = true ]; then
    # Check if we have valid JSON output
    if jq empty "$DEPLOY_OUTPUT" 2>/dev/null; then
        # Extract deployment status
        DEPLOY_STATUS=$(jq -r '.result.deployResult.details.runTestResult.outcome // .result.deployResult.success' "$DEPLOY_OUTPUT" 2>/dev/null || echo "unknown")
        
        if [ "$RUN_TESTS" = "true" ]; then
            # Extract test results from deployment output
            if jq '.result.deployResult.details.runTestResult' "$DEPLOY_OUTPUT" > "$TEST_RESULT" 2>/dev/null; then
                # Extract test summary
                jq '.result.deployResult.details.runTestResult' "$DEPLOY_OUTPUT" > "$TEST_SUMMARY" 2>/dev/null || true
                
                # Get test outcome
                TEST_OUTCOME=$(jq -r '.outcome // "Unknown"' "$TEST_SUMMARY" 2>/dev/null || echo "Unknown")
                
                if [ "$TEST_OUTCOME" = "Passed" ]; then
                    success "Deployment and tests completed successfully!"
                    print_summary "$TEST_SUMMARY"
                else
                    error "Tests failed during deployment with outcome: $TEST_OUTCOME"
                    print_failures "$DEPLOY_OUTPUT" "$ORG_ALIAS"
                    # cat "$DEPLOY_OUTPUT"
                    exit 1
                fi
            else
                success "Deployment completed successfully!"
                log "Test results not available in deployment output"
                # cat "$DEPLOY_OUTPUT"
            fi
        else
            success "Deployment completed successfully!"
            # cat "$DEPLOY_OUTPUT"
        fi
    else
        # Non-JSON output, display as-is
        success "Deployment completed successfully!"
        # cat "$DEPLOY_OUTPUT"
    fi
else
    # Deployment failed
    error "Deployment failed in $ORG_ALIAS"
    # cat "$DEPLOY_OUTPUT"
    error_message=$(jq -r '.result.deployResult.errorMessage // empty' "$DEPLOY_OUTPUT")
    if [ -n "$error_message" ]; then
        error "Deployment error: $error_message"
    fi
    exit 1
fi