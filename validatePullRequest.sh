#!/bin/bash

# =============================================================================
# validatePullRequest.sh
# =============================================================================
# Attempts validation across multiple validation orgs when primary org is busy.
# Tries up to 4 validation orgs sequentially until one succeeds or all are busy.
#
# Usage:
#   ./validatePullRequest.sh SERVER_KEY KEY2 USER2 KEY3 USER3 KEY4 USER4
#
# Parameters:
#   SERVER_KEY      - Base64 encoded JWT server key
#   CONSUMERKEY_VAL2/3/4 - Consumer keys for fallback orgs
#   USERNAME_VAL2/3/4    - Usernames for fallback orgs
#
# Exit Codes:
#   0 - Validation succeeded
#   1 - Validation failed (non-queue issue) or all orgs busy
# =============================================================================

# Region: Default values
SERVER_KEY=""
CONSUMERKEY_VAL2=""
USERNAME_VAL2=""
CONSUMERKEY_VAL3=""
USERNAME_VAL3=""
CONSUMERKEY_VAL4=""
USERNAME_VAL4=""
# End region

# Constants
FORCE_APP_PATH="force-app/main"
MAX_VALIDATION_ORGS=4

# Color codes
NC="\033[0m"
BOLD="\033[1m"
BLUE="\033[0;34m"
GREEN="\033[0;32m"
RED="\033[0;31m"
YELLOW="\033[0;33m"

log_info() {
    echo -e "${BLUE}${BOLD}[$(date '+%Y-%m-%d %H:%M:%S')] ⓘ $1${NC}"
}

log_success() {
    echo -e "${GREEN}${BOLD}[$(date '+%Y-%m-%d %H:%M:%S')] ✅ $1${NC}"
}

log_error() {
    echo -e "${RED}${BOLD}[$(date '+%Y-%m-%d %H:%M:%S')] ❌ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}${BOLD}[$(date '+%Y-%m-%d %H:%M:%S')] ⚠️ $1${NC}"
}

# Function to authenticate and validate on a specific org
authenticate_and_validate() {
    local counter="$1"
    local consumerkey=""
    local username=""

    # Map counter to credentials
    case $counter in
        2)
            consumerkey=$CONSUMERKEY_VAL2
            username=$USERNAME_VAL2
            ;;
        3)
            consumerkey=$CONSUMERKEY_VAL3
            username=$USERNAME_VAL3
            ;;
        4)
            consumerkey=$CONSUMERKEY_VAL4
            username=$USERNAME_VAL4
            ;;
        *)
            log_error "Invalid counter: $counter"
            return 1
            ;;
    esac

    local targetAliasOrg="VAL$counter"
    local test_output="test_output${counter}.txt"
    local deploy_output="deploy_output${counter}.txt"

    log_info "=========================================="
    log_info "Attempting validation on: $targetAliasOrg ($username)"
    log_info "=========================================="

    # Check if deployment is needed
    if [ -f "manifest/no-deployment-flag.txt" ]; then
        log_success "No Salesforce files changed. Skipping validation in $targetAliasOrg as no deployment is needed."
        return 0
    fi

    # Authenticate to validation org
    log_info "Authenticating to $targetAliasOrg..."
    if ! sfdx force:auth:jwt:grant \
        --client-id "$consumerkey" \
        --jwt-key-file server.key \
        --username "$username" \
        --alias "$targetAliasOrg" > /dev/null 2>&1; then
        log_error "Authentication failed for $targetAliasOrg"
        return 1
    fi

    # Quick health check
    log_info "Checking org health for $targetAliasOrg..."
    if ! sf org display --target-org "$targetAliasOrg" > /dev/null 2>&1; then
        log_warning "Org $targetAliasOrg is not responding. Trying next org..."
        return 2  # Special code: skip this org
    fi

    # Determine deployment method
    if [ -f "manifest/changed-components.xml" ]; then
        DEPLOY_SOURCE="manifest/changed-components.xml"
        DEPLOY=(--manifest "$DEPLOY_SOURCE")
        log_info "📦 Deploying specific components from manifest file"
    else
        DEPLOY_SOURCE="$FORCE_APP_PATH"
        DEPLOY=(-d "$DEPLOY_SOURCE")
        log_info "📦 Deploying all files (no manifest available)"
    fi

    # Check if tests are needed
    if [ -f "manifest/no-test-flag.txt" ] || [ ! -f "manifest/changed-components.xml" ]; then
        log_info "✅ No tests needed. Validating deployment only in $targetAliasOrg."

        touch "$deploy_output"
        chmod 666 "$deploy_output"

        log_info "Starting deployment validation..."
        sf project deploy start --target-org "$targetAliasOrg" "${DEPLOY[@]}" -c --dry-run -w 60 > "$deploy_output" 2>&1

        if grep -iq "Status.*Succeeded" "$deploy_output"; then
            log_success "Deployment validation succeeded on $targetAliasOrg"
            cat "$deploy_output"
            return 0
        elif grep -iq "This test is already in the execution queue\|already in progress\|UNABLE_TO_LOCK_ROW" "$deploy_output"; then
            log_warning "Org $targetAliasOrg is busy. Trying next org..."
            cat "$deploy_output"
            return 2  # Special code: org busy
        else
            log_error "Deployment validation failed on $targetAliasOrg"
            cat "$deploy_output"
            return 1
        fi
    fi

    # Run tests if Apex files changed
    log_info "🧪 Apex files changed. Running tests in $targetAliasOrg..."

    touch "$test_output"
    chmod 666 "$test_output"
    touch "$deploy_output"
    chmod 666 "$deploy_output"

    # Generate targeted test list or fall back to RunLocalTests
    local test_level="RunLocalTests"
    local test_args=""
    if [ -x "./scripts/pipeline/generateTestList.sh" ]; then
        local test_list
        test_list=$(./scripts/pipeline/generateTestList.sh 2>/dev/null || true)
        if [ -n "$test_list" ]; then
            test_level="RunSpecifiedTests"
            test_args="--tests $test_list"
            log_info "Running targeted tests: $test_list"
        else
            log_info "No specific tests found, falling back to RunLocalTests"
        fi
    fi

    # Run unit tests
    sf apex run test -c -l "$test_level" $test_args --target-org "$targetAliasOrg" -r human -w 60 -y > "$test_output" 2>&1
    TEST_EXIT_CODE=$?

    # Check if tests are queued
    if grep -iq "This test is already in the execution queue\|already in progress\|UNABLE_TO_LOCK_ROW" "$test_output"; then
        log_warning "Test queue is busy in $targetAliasOrg. Trying next org..."
        cat "$test_output"
        return 2  # Special code: org busy
    fi

    # Check test results
    if [ $TEST_EXIT_CODE -ne 0 ] || grep -iq "Outcome.*Failed" "$test_output"; then
        log_error "Tests failed in $targetAliasOrg"
        cat "$test_output"
        return 1
    fi

    log_success "Tests passed in $targetAliasOrg"

    # Deploy after successful tests
    log_info "Starting deployment validation in $targetAliasOrg..."
    sf project deploy start --target-org "$targetAliasOrg" "${DEPLOY[@]}" -c --dry-run --ignore-conflicts -w 60 > "$deploy_output" 2>&1
    DEPLOY_EXIT_CODE=$?

    # Check if deployment is queued
    if grep -iq "This test is already in the execution queue\|already in progress\|UNABLE_TO_LOCK_ROW" "$deploy_output"; then
        log_warning "Deployment queue is busy in $targetAliasOrg. Trying next org..."
        cat "$deploy_output"
        return 2  # Special code: org busy
    fi

    if [ $DEPLOY_EXIT_CODE -eq 0 ] && grep -iq "Status.*Succeeded" "$deploy_output"; then
        log_success "Deployment validation succeeded on $targetAliasOrg"
        cat "$deploy_output"
        return 0
    else
        log_error "Deployment validation failed on $targetAliasOrg"
        cat "$deploy_output"
        return 1
    fi
}

# Parse command line arguments
if [ $# -lt 7 ]; then
    log_error "Insufficient arguments provided. Expected 7 arguments: SERVER_KEY KEY2 USER2 KEY3 USER3 KEY4 USER4"
    exit 1
fi

SERVER_KEY=$1
CONSUMERKEY_VAL2=$2
USERNAME_VAL2=$3
CONSUMERKEY_VAL3=$4
USERNAME_VAL3=$5
CONSUMERKEY_VAL4=$6
USERNAME_VAL4=$7

# Decode server key once
log_info "Decoding server key..."
base64 -d <<< "$SERVER_KEY" > server.key
chmod 600 server.key

# Check if deployment is needed (early exit)
if [ -f "manifest/no-deployment-flag.txt" ]; then
    log_success "No Salesforce files changed. No validation needed."
    exit 0
fi

# Main validation loop - try each org sequentially
counter=2
BUSY_ORGS=()

while [ $counter -le $MAX_VALIDATION_ORGS ]; do
    # Check if previous org had a queue issue
    prev_counter=$((counter - 1))

    if [ $counter -eq 2 ]; then
        # First fallback attempt - check if VAL1 (from main pipeline) had queue issue
        if [ ! -f "test_output1.txt" ] || ! grep -iq "This test is already in the execution queue" "test_output1.txt"; then
            log_error "Primary validation org (VAL1) failed for non-queue reason. Check main pipeline logs."
            exit 1
        fi
        log_warning "Primary validation org is busy. Trying fallback orgs..."
    fi

    # Attempt validation on current org
    authenticate_and_validate "$counter"
    RESULT=$?

    case $RESULT in
        0)
            # Success!
            log_success "✅ Validation completed successfully on VAL$counter"
            exit 0
            ;;
        1)
            # Hard failure (not queue related)
            log_error "Validation failed on VAL$counter for non-queue reason"
            exit 1
            ;;
        2)
            # Org busy, try next
            BUSY_ORGS+=("VAL$counter")
            log_warning "VAL$counter is busy. Attempting next org..."
            counter=$((counter + 1))
            ;;
        *)
            log_error "Unexpected return code: $RESULT"
            exit 1
            ;;
    esac
done

# If we reach here, all orgs are busy
log_error "All validation orgs are busy or unavailable"
log_info "Busy orgs: ${BUSY_ORGS[*]}"
log_info "Please retry the pipeline in a few minutes or wait for other pipelines to complete"
exit 1