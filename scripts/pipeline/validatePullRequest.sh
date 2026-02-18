#!/bin/bash
set -e
trap cleanup EXIT

# =============================================================================
# validatePullRequest.sh
# =============================================================================
# This script validates a Salesforce deployment using JWT authentication.
# It performs a series of checks and validations across multiple orgs,
# with automatic fallback if an org is busy.
#
# Usage:
#   ./validatePullRequest.sh \
#     <server_key> \
#     <VAL1_consumer_key> <VAL1_username> \
#     <VAL2_consumer_key> <VAL2_username> \
#     <VAL3_consumer_key> <VAL3_username> \
#     <VAL4_consumer_key> <VAL4_username>
#
# Parameters:
#   server_key         - Base64 encoded server key for JWT authentication
#   VAL1_consumer_key  - Consumer key for first validation org
#   VAL1_username      - Username for first validation org
#   VAL2_consumer_key  - Consumer key for second validation org
#   VAL2_username      - Username for second validation org
#   VAL3_consumer_key  - Consumer key for third validation org
#   VAL3_username      - Username for third validation org
#   VAL4_consumer_key  - Consumer key for fourth validation org
#   VAL4_username      - Username for fourth validation org
#
# Features:
#   - JWT-based authentication
#   - Automatic fallback to next org if current is busy
#   - Test execution with detailed reporting
#   - Deployment validation
#   - Secure temporary file handling
#   - Color-coded output
#
# Requirements:
#   - Salesforce CLI installed and configured
#   - jq for JSON processing
#   - base64 for key decoding
#   - Valid server key and org credentials
#
# Notes:
#   - Creates temporary files for secure key handling
#   - Cleans up all temporary files on exit
#   - Provides detailed test execution reports
#   - Supports multiple validation orgs for redundancy
# =============================================================================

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
TEST_SUMMARY=$(mktemp)
TEST_FAILURES=$(mktemp)
FORMATTED_OUTPUT=$(mktemp)

# ============================
# LOGGING & CLEANUP UTILITIES
# ============================
# Logs a message with a given level and color
log_message() {
    local color="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - $msg${NC}"
}

# Logs an info message
log_info() {
    log_message "$BLUE" "ⓘ - $1"
}

# Logs a success message
log_success() {
    log_message "$GREEN" "✅ - $1"
}

# Logs a warning message
log_warning() {
    log_message "$YELLOW" "⚠️ - $1"
}

# Logs an error message
log_error() {
    log_message "$RED" "❌ - $1"
}

# Logs an error and exits
handle_error() {
    log_error "$1"
    exit 1
}

# Cleanup temp files on script exit (successful or error)
cleanup() {
    log_info "Cleaning up temporary files..."
    rm -f "$SERVER_KEY_FILE" "$AUTH_OUTPUT" "$DEPLOY_OUTPUT" "$TEST_RESULT" "$TEST_SUMMARY" "$TEST_FAILURES" "$FORMATTED_OUTPUT"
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
    local summary_file="$1"

    # Validate that summary file exists and contains valid JSON
    if [ ! -s "$summary_file" ] || ! jq empty "$summary_file" 2>/dev/null; then
        log_error "Invalid or empty test summary JSON"
        return 1
    fi

    # Check if the required fields exist before processing
    if ! jq -e '.outcome and .testsRan and .testRunId and .orgId and .username and .orgWideCoverage' "$summary_file" >/dev/null 2>&1; then
        log_error "Test summary is missing required fields"
        return 1
    fi

    echo "=================="
    echo -e "${GREEN}${BOLD} ✅ TEST SUMMARY ${NC}"
    echo "=================="

    # Process the summary into a formatted output file
    jq -r '.outcome,.testsRan,.testRunId,.orgId,.username,.orgWideCoverage' "$summary_file" | while IFS= read -r outcome && \
        IFS= read -r testsRan && \
        IFS= read -r testRunId && \
        IFS= read -r orgId && \
        IFS= read -r username && \
        IFS= read -r orgWideCoverage; do
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "🟢 Outcome:" "${outcome:-Unknown}"
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "🧪 Tests Ran:" "${testsRan:-0}"
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "🆔 Test Run ID:" "${testRunId:-N/A}"
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "🏢 Org ID:" "${orgId:-N/A}"
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "👤 Username:" "${username:-N/A}"
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "📊 Org Wide Coverage (%):" "${orgWideCoverage:-0}"
    done
}

# Prints a clean summary of the test execution when failed:
print_failures() {
    local test_result_file="$1"
    local alias="$2"

    # Validate that test result file exists and contains valid JSON
    if [ ! -s "$test_result_file" ] || ! jq empty "$test_result_file" 2>/dev/null; then
        log_error "Invalid or empty test result JSON"
        cat "$test_result_file" >&2
        return 1
    fi

    # Check if the required structure exists
    if ! jq -e '.result.tests' "$test_result_file" >/dev/null 2>&1; then
        log_error "Test result is missing required structure"
        cat "$test_result_file" >&2
        return 1
    fi

    # Extract test counts to variables - optimized to use a single jq call
    local test_counts
    test_counts=$(jq -r '.result.tests | [length, (map(select(.Outcome == "Fail")) | length)] | @tsv' "$test_result_file")
    read -r total_tests failed_tests <<< "$test_counts"

    echo -e "${RED}${BOLD}⚠️ TEST FAILURES in org: $alias${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    echo -e "${YELLOW}${BOLD}Failure Summary:${NC} ${RED}${failed_tests}${NC} out of ${BOLD}${total_tests}${NC} tests failed"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"

    # Process failures in chunks to avoid argument list issues
    jq -r '.result.tests[] | select(.Outcome == "Fail") | [.MethodName, .ApexClass.Name, .Message, .StackTrace] | @tsv' "$test_result_file" | while IFS=$'\t' read -r method class message stack; do
        # Format and print each failure directly
        printf "${RED}${BOLD}🧪 Test Method: %s${NC}\n" "${method:-Unknown}"
        printf "${CYAN}📘 Class: %s${NC}\n" "${class:-Unknown}"
        printf "${YELLOW}💬 Message: %s${NC}\n" "${message:-No message}"
        printf "${NC}📄 Stack Trace: %s${NC}\n" "${stack:-No stack trace}"
        printf "${BLUE}────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────${NC}\n"
    done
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
    chmod 600 "$SERVER_KEY_FILE"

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

    # Check if manifest exists and is not empty
    if [ ! -f ./manifest/changed-components.xml ]; then
        log_info "No manifest file found. Skipping validation."
        exit 0
    fi

    # Optionally, check if manifest is empty (no <types> tag)
    if grep -q "<version>" ./manifest/changed-components.xml && ! grep -q "<types>" ./manifest/changed-components.xml; then
        log_info "Manifest is empty. No deployment needed. Skipping validation."
        exit 0
    fi

    # Cleanup old flows in the org
    chmod +x ./cleanupOldFlows.sh
    ./cleanupOldFlows.sh $alias

    # Check if manifest contains ApexClass or ApexTrigger
    chmod +x ./checkTestsNeeded.sh
    if ./checkTestsNeeded.sh; then
        RUN_TESTS=true
    else
        RUN_TESTS=false
    fi

    # Deployment (dry-run disabled to simulate full validation)
    log_info "Starting deployment to $alias..."
    sf project deploy start --target-org "$alias" --manifest ./manifest/changed-components.xml -c -w 180 --concise >"$DEPLOY_OUTPUT" 2>&1 || true

    # Check for deployment success
    if grep -iq "Status: Succeeded" "$DEPLOY_OUTPUT"; then
        log_success "Deployment succeeded in $alias"
        cat "$DEPLOY_OUTPUT"
        
        if [ "$RUN_TESTS" = true ]; then
            # Run tests after successful deploy
            log_info "======================================="
            log_info "Running tests in $alias..."
            log_info "======================================="
            test_output=$(sf apex run test -c -l RunLocalTests --target-org "$alias" --json -w 180 -y 2>&1) || true
            echo "$test_output" > "$TEST_RESULT"

            # Validate the test output is valid JSON
            if ! jq empty "$TEST_RESULT" 2>/dev/null; then
                log_error "Invalid JSON in test results"
                cat "$TEST_RESULT"
                exit 1
            fi

            # Extract summary to a separate file
            if ! jq -r '.result.summary' "$TEST_RESULT" > "$TEST_SUMMARY"; then
                log_error "Failed to extract test summary"
                exit 1
            fi

            # Get outcome from the summary file
            if ! outcome=$(jq -r '.outcome' "$TEST_SUMMARY"); then
                log_error "Failed to extract test outcome"
                exit 1
            fi

            if [ "$outcome" == "Passed" ]; then
                print_summary "$TEST_SUMMARY"
                exit 0
            else
                log_error "Tests failed in $alias with outcome: $outcome"
                print_failures "$TEST_RESULT" "$alias"
                exit 1
            fi
        else
            log_info "No Apex classes or triggers in manifest. No tests run."
            exit 0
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

    log_info "📦 Installing required tools..."
    apt-get update > /dev/null
    apt-get install -y jq libxml2-utils > /dev/null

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
