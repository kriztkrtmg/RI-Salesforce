#!/bin/bash
set -e
trap cleanup EXIT

# ============================
# SCRIPT METADATA
# ============================
# Script: validatePullRequest.sh
# Description: Validates a Salesforce deployment using JWT authentication.
#              It checks for test/deploy queue availability and tries fallback orgs if the current one is busy.
# Author: Ranjan
# Date: 2025-05-16
#
# Usage:
# ./validatePullRequest.sh \
#   <server_key> \
#   <VAL1_consumer_key> <VAL1_username> \
#   <VAL2_consumer_key> <VAL2_username> \
#   <VAL3_consumer_key> <VAL3_username> \
#   <VAL4_consumer_key> <VAL4_username>

# ============================
# CONFIGURATION
# ============================

# Path to the source directory of the Salesforce project
FORCE_APP_PATH="force-app/main"

# ============================
# COLOR SETTINGS
# ============================
NC="\033[0m"   # No Color / Reset
BOLD="\033[1m" # Bold

RED="\033[0;31m"
GREEN="\033[0;32m"
BLUE="\033[0;34m"
CYAN="\033[0;36m"
YELLOW="\033[1;33m"

# ============================
# TEMP FILES SETUP
# ============================
# Create secure temp files using mktemp
SERVER_KEY_FILE=$(mktemp)
AUTH_OUTPUT=$(mktemp)
DEPLOY_OUTPUT=$(mktemp)
TEST_RESULT=$(mktemp)

# ============================
# LOGGING & CLEANUP UTILITIES
# ============================
# Logs a message with a given level and color
log_message() {
    local level="$1"
    local color="$2"
    local msg="$3"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - [$level] - $msg${NC}"
}

# Logs an info message
log_info() {
    log_message "INFO" "$BLUE" "$1"
}

# Logs a success message
log_success() {
    log_message "SUCCESS" "$GREEN" "$1"
}

# Logs a warning message
log_warning() {
    log_message "WARNING" "$YELLOW" "$1"
}

# Logs an error message
log_error() {
    log_message "ERROR" "$RED" "$1"
}

# Logs an error and exits
handle_error() {
    log_error "$1"
    exit 1
}

# Cleanup temp files on script exit (successful or error)
cleanup() {
    log_info "Cleaning up temporary files..."
    rm -f "$SERVER_KEY_FILE" "$AUTH_OUTPUT" "$DEPLOY_OUTPUT" "$TEST_RESULT"
    log_info "Completed cleanup... Pipeline Completed!!"
}

# ============================
# INITIAL SETUP
# ============================

setup() {
    log_info "Starting validation process..."

    # Validate minimum number of arguments (1 + 4 orgs * 2 each = 9 total)
    if [ $# -lt 9 ]; then
        handle_error "Insufficient arguments provided. Expected at least 9 arguments."
    fi
}

# ============================
# DISPLAY OUTPUT FUNCTIONS
# ============================
# Prints a clean summary of the test execution when passed:
print_summary() {
    local summary="$1"

    echo "=================="
    echo -e "${GREEN}${BOLD} ✅ TEST SUMMARY ${NC}"
    echo "=================="

    jq -r '
    {
        "🟢 Outcome": .outcome,
        "🧪 Tests Ran": .testsRan,
        "🆔 Test Run ID": .testRunId,
        "🏢 Org ID": .orgId,
        "👤 Username": .username,
        "📊 Org Wide Coverage (%)": .orgWideCoverage
      }
    | to_entries[]
    | [.key, .value]
    | @tsv
  ' <<<"$summary" | while IFS=$'\t' read -r key value; do
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "$key:" "$value"
    done
}

# Prints a clean summary of the test execution when failed:
print_failures() {
    local test_result_json="$1"
    local alias="$2"

    local total_tests failed_tests

    total_tests=$(jq '.result.tests | length' <<<"$test_result_json")
    failed_tests=$(jq '[.result.tests[] | select(.Outcome == "Fail")] | length' <<<"$test_result_json")

    echo -e "${RED}${BOLD}⚠️ TEST FAILURES in org: $alias${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    echo -e "${YELLOW}${BOLD}Failure Summary:${NC} ${RED}${failed_tests}${NC} out of ${BOLD}${total_tests}${NC} tests failed"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"

    jq -r '
    .result.tests[]
    | select(.Outcome == "Fail")
    | "🧪 Test Method: \(.MethodName)\n📘 Class: \(.ApexClass.Name)\n💬 Message: \(.Message | gsub("\\n"; " "))\n📄 Stack Trace: \(.StackTrace | gsub("\\n"; " "))\n---"
  ' <<<"$test_result_json" | awk -v red="$RED" -v yellow="$YELLOW" -v blue="$BLUE" -v cyan="$CYAN" -v bold="$BOLD" -v nc="$NC" '
    /^🧪/ { print bold red $0 nc; next }
    /^📘/ { print cyan $0 nc; next }
    /^💬/ { print yellow $0 nc; next }
    /^📄/ { print nc $0 nc; next }
    /^---/ { print blue "────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────" nc; next }
    { print }
  '
}

# ============================
# VALIDATION CHECKS
# ============================

# Returns true if tests are already queued or processing
is_test_queue_busy() {
    local alias="$1"

    log_info "Checking for ongoing test runs in $alias..."
    local queued_count
    queued_count=$(sf data query \
        --query "SELECT COUNT() FROM ApexTestQueueItem WHERE Status IN ('Queued', 'Processing')" \
        --target-org "$alias" --json | jq -r '.result.totalSize' || echo 0)

    if [ "$queued_count" -gt 0 ]; then
        log_warning "Test(s) already queued or processing in $alias. Skipping..."
        return 0
    else
        return 1
    fi
}

# Returns true if a deployment is already queued or in progress
is_deployment_in_progress() {
    local alias="$1"

    log_info "Checking for ongoing deployments in $alias..."
    local ongoing_deployments
    ongoing_deployments=$(sf data query \
        --query "SELECT Id FROM DeployRequest WHERE Status IN ('Queued', 'InProgress')" \
        --target-org "$alias" --use-tooling-api --json | jq '.result.records | length' || echo 0)

    if [ "$ongoing_deployments" -gt 0 ]; then
        log_warning "Deployment(s) already in progress in $alias. Skipping..."
        return 0
    else
        return 1
    fi
}

# ============================
# VALIDATION ATTEMPT PER ORG
# ============================

# Tries validation (auth + deploy + test) on one org
try_validation_org() {
    local org_number=$1
    local server_key=$2
    local consumer_key=$3
    local username=$4
    local alias="VAL${org_number}"

    log_info "Attempting validation with org #${org_number} (${username})"
    log_info "Decoding server key..."

    # Decode server key to temp file
    base64 -d <<<"$server_key" >"$SERVER_KEY_FILE"
    chmod 666 "$SERVER_KEY_FILE"

    # Authenticate using JWT
    log_info "Authenticating to $alias..."
    if ! sf org login jwt \
        --client-id "$consumer_key" \
        --jwt-key-file "$SERVER_KEY_FILE" \
        --username "$username" \
        --alias "$alias" &>"$AUTH_OUTPUT"; then

        log_error "Authentication failed for $alias"
        cat "$AUTH_OUTPUT"
        return 1
    fi

    log_success "Authentication successful for $alias"

    # Skip if test queue or deployment is busy
    is_test_queue_busy "$alias" && return 1
    is_deployment_in_progress "$alias" && return 1

    # Deployment (dry-run disabled to simulate full validation)
    log_info "Starting deployment to $alias..."
    sf project deploy start --target-org "$alias" -d "$FORCE_APP_PATH" -c -w 30 --concise >"$DEPLOY_OUTPUT" 2>&1 || true

    # Check for deployment success
    if grep -iq "Status: Succeeded" "$DEPLOY_OUTPUT"; then
        log_success "Deployment succeeded in $alias"
        cat "$DEPLOY_OUTPUT"
        log_info "======================================="

        # Run tests after successful deploy
        log_info "Running tests in $alias..."
        test_output=$(sf apex run test -c -l RunLocalTests --target-org "$alias" --json -w 60 -y 2>&1) || true
        echo "$test_output" >"$TEST_RESULT"

        # Parse top-level summary from JSON
        summary=$(jq -r '.result.summary' "$TEST_RESULT")
        outcome=$(jq -r '.result.summary.outcome' "$TEST_RESULT")

        if [ "$outcome" == "Passed" ]; then
            print_summary "$summary"
            exit 0
        else
            print_failures "$(cat "$TEST_RESULT")" "$alias"
            exit 1
        fi

    else
        # Deployment failed
        cat "$DEPLOY_OUTPUT"
        handle_error "Deployment unsuccessful in $alias"
    fi
}

# ============================
# MAIN SCRIPT EXECUTION
# ============================

main() {
    setup "$@"

    local SERVER_KEY="$1"

    # Map orgs: (org_number, consumer_key, username)
    ORGS=(
        # org_number consumer_key username
        "1 $2 $3" # VAL1
        "2 $4 $5" # VAL2
        "3 $6 $7" # VAL3
        "4 $8 $9" # VAL4
    )

    # Attempt validation for each org in order
    for org_config in "${ORGS[@]}"; do
        read -r org_number consumer_key username <<<"$org_config"

        log_info "======================================="
        log_info "Trying validation org #${org_number}"
        log_info "======================================="

        if try_validation_org "$org_number" "$SERVER_KEY" "$consumer_key" "$username"; then
            log_success "Validation succeeded with org #${org_number}"
            exit 0
        else
            log_warning "Validation failed or skipped for org #${org_number}, trying next..."
        fi
    done

    # All orgs failed or were busy
    handle_error "All validation orgs are busy, failed, or unavailable. Please retry later."
}

# Start the main function with all CLI args
main "$@"
