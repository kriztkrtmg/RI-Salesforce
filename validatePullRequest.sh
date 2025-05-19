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
PACKAGE_XML_PATH="manifest/package.xml"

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
    jq -r '
    {
        "🟢 Outcome": (.outcome // "Unknown"),
        "🧪 Tests Ran": (.testsRan // 0),
        "🆔 Test Run ID": (.testRunId // "N/A"),
        "🏢 Org ID": (.orgId // "N/A"),
        "👤 Username": (.username // "N/A"),
        "📊 Org Wide Coverage (%)": (.orgWideCoverage // 0)
      }
    | to_entries[]
    | [.key, .value]
    | @tsv' "$summary_file" > "$FORMATTED_OUTPUT"

    # Read and display the formatted output
    while IFS=$'\t' read -r key value; do
        printf "${YELLOW}${BOLD}%-28s${NC} %s\n" "$key:" "$value"
    done < "$FORMATTED_OUTPUT"
}

# Prints a clean summary of the test execution when failed:
print_failures() {
    local test_result_file="$1"
    local alias="$2"

    # Validate that test result file exists and contains valid JSON
    if [ ! -s "$test_result_file" ] || ! jq empty "$test_result_file" 2>/dev/null; then
        log_error "Invalid or empty test result JSON"
        return 1
    fi

    # Check if the required structure exists
    if ! jq -e '.result.tests' "$test_result_file" >/dev/null 2>&1; then
        log_error "Test result is missing required structure"
        return 1
    fi

    # Extract test counts to variables
    local total_tests failed_tests
    total_tests=$(jq -r '.result.tests | length // 0' "$test_result_file")
    failed_tests=$(jq -r '[.result.tests[] | select(.Outcome == "Fail")] | length // 0' "$test_result_file")

    echo -e "${RED}${BOLD}⚠️ TEST FAILURES in org: $alias${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    echo -e "${YELLOW}${BOLD}Failure Summary:${NC} ${RED}${failed_tests}${NC} out of ${BOLD}${total_tests}${NC} tests failed"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"

    # Process failures into a formatted output file
    jq -r '
    .result.tests[]
    | select(.Outcome == "Fail")
    | "🧪 Test Method: \(.MethodName // "Unknown")\n📘 Class: \(.ApexClass.Name // "Unknown")\n💬 Message: \(.Message // "No message" | gsub("\\n"; " "))\n📄 Stack Trace: \(.StackTrace // "No stack trace" | gsub("\\n"; " "))\n---"' "$test_result_file" > "$TEST_FAILURES"

    # Display the formatted failures
    awk -v red="$RED" -v yellow="$YELLOW" -v blue="$BLUE" -v cyan="$CYAN" -v bold="$BOLD" -v nc="$NC" '
    /^🧪/ { print bold red $0 nc; next }
    /^📘/ { print cyan $0 nc; next }
    /^💬/ { print yellow $0 nc; next }
    /^📄/ { print nc $0 nc; next }
    /^---/ { print blue "────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────" nc; next }
    { print }
    ' "$TEST_FAILURES"
}

# ============================
# MANIFEST GENERATION
# ============================

# Gets the list of changed files between branches
get_changed_files() {
    local source_branch="$1"
    local target_branch="$2"
    
    log_info "Getting changed files between $source_branch and $target_branch..."
    
    # Fetch both branches to ensure they are available
    log_info "Fetching source branch: $source_branch"
    git fetch origin "$source_branch" || {
        log_error "Failed to fetch source branch: $source_branch"
        return 1
    }
    
    log_info "Fetching target branch: $target_branch"
    git fetch origin "$target_branch" || {
        log_error "Failed to fetch target branch: $target_branch"
        return 1
    }
    
    # Get the list of changed files strictly in the force-app/main directory
    local changed_files
    changed_files=$(git diff --name-only "origin/$target_branch" "origin/$source_branch" | grep "^force-app/main/" || true)
    
    if [ -z "$changed_files" ]; then
        log_warning "No changes found in force-app/main between $source_branch and $target_branch"
        return 1
    fi
    
    echo "$changed_files"
    return 0
}

# Checks if changes contain Apex code
has_apex_changes() {
    local changed_files="$1"
    
    # Check if any changed files are Apex classes or triggers
    echo "$changed_files" | grep -q -E "\.(cls|trigger)$" && return 0 || return 1
}

# Generates manifest using SF CLI
generate_manifest() {
    local source_branch="$1"
    local target_branch="$2"
    
    log_info "Generating manifest using SF CLI..."
    
    # Create manifest directory if it doesn't exist
    mkdir -p manifest
    
    # Get changed files
    local changed_files
    changed_files=$(get_changed_files "$source_branch" "$target_branch")
    local exit_code=$?
    
    if [ $exit_code -ne 0 ]; then
        log_info "No changes detected. Skipping validation."
        return 2  # Special exit code to indicate no changes
    fi
    
    # Create a temporary file with the list of changed files
    local temp_file
    temp_file=$(mktemp)
    echo "$changed_files" > "$temp_file"
    
    # Generate manifest using SF CLI
    if ! sf project generate manifest \
        --source-dir "$FORCE_APP_PATH" \
        --output-dir manifest \
        --file-list "$temp_file" \
        --api-version 58.0; then
        
        log_error "Failed to generate manifest"
        rm -f "$temp_file"
        return 1
    fi
    
    rm -f "$temp_file"
    log_success "Generated manifest at $PACKAGE_XML_PATH"
    return 0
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
    local source_branch=$5
    local target_branch=$6
    local alias="VAL${org_number}"

    log_info "Attempting validation with org #${org_number} (${username})"
    log_info "Decoding server key..."

    # Generate manifest using SF CLI
    generate_manifest "$source_branch" "$target_branch"
    local manifest_status=$?
    
    # If no changes were detected, exit successfully
    if [ $manifest_status -eq 2 ]; then
        log_success "No changes detected between branches. Validation skipped."
        exit 0
    fi
    
    # If manifest generation failed for other reasons, exit with error
    if [ $manifest_status -ne 0 ]; then
        log_error "Failed to generate manifest"
        return 1
    fi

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

    # Get changed files to check if we need to run tests
    local changed_files
    changed_files=$(get_changed_files "$source_branch" "$target_branch")
    local should_run_tests=false
    
    if has_apex_changes "$changed_files"; then
        should_run_tests=true
        log_info "Apex changes detected. Tests will be run after deployment."
    else
        log_info "No Apex changes detected. Skipping test execution."
    fi

    # Deployment using manifest
    log_info "Starting deployment to $alias..."
    if ! sf project deploy start \
        --target-org "$alias" \
        --manifest "$PACKAGE_XML_PATH" \
        --wait 30 \
        --concise >"$DEPLOY_OUTPUT" 2>&1; then
        
        cat "$DEPLOY_OUTPUT"
        handle_error "Deployment unsuccessful in $alias"
    fi

    log_success "Deployment succeeded in $alias"
    cat "$DEPLOY_OUTPUT"
    log_info "======================================="

    # Run tests only if Apex changes were detected
    if [ "$should_run_tests" = true ]; then
        log_info "Running tests in $alias..."
        test_output=$(sf apex run test -c -l RunLocalTests --target-org "$alias" --json -w 60 -y 2>&1) || true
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
            print_failures "$TEST_RESULT" "$alias"
            exit 1
        fi
    else
        log_success "Skipping test execution as no Apex changes were detected"
        exit 0
    fi
}

# ============================
# MAIN SCRIPT EXECUTION
# ============================

main() {
    setup "$@"

    local SERVER_KEY="$1"
    local SOURCE_BRANCH="$2"
    local TARGET_BRANCH="$3"

    # Map orgs: (org_number, consumer_key, username)
    ORGS=(
        # org_number consumer_key username
        "1 $4 $5" # VAL1
        "2 $6 $7" # VAL2
        "3 $8 $9" # VAL3
        "4 ${10} ${11}" # VAL4
    )

    # Attempt validation for each org in order
    for org_config in "${ORGS[@]}"; do
        read -r org_number consumer_key username <<<"$org_config"

        log_info "======================================="
        log_info "Trying validation org #${org_number}"
        log_info "======================================="

        if try_validation_org "$org_number" "$SERVER_KEY" "$consumer_key" "$username" "$SOURCE_BRANCH" "$TARGET_BRANCH"; then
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
