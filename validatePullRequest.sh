#!/bin/bash
set -e
trap cleanup EXIT

# Script: validatePullRequest.sh
# Description: Validates a Salesforce deployment using JWT authentication.
#              It checks for test/deploy queue availability and tries fallback orgs if the current one is busy.
# Usage:
# ./validatePullRequest.sh \
#   <server_key> \
#   <VAL1_consumer_key> <VAL1_username> \
#   <VAL2_consumer_key> <VAL2_username> \
#   <VAL3_consumer_key> <VAL3_username> \
#   <VAL4_consumer_key> <VAL4_username>

# Path to the source directory of the Salesforce project
FORCE_APP_PATH="force-app/main"
MAX_ATTEMPTS=4

# Color settings for better readability
NC="\033[0m"     # Reset
BOLD="\033[1m"   # Bold
RED="\033[0;31m" # Red
GREEN="\033[0;32m" # Green
BLUE="\033[0;34m" # Blue
CYAN="\033[0;36m" # Cyan
YELLOW="\033[1;33m" # Yellow

# Array to hold consumer keys and usernames
CONSUMER_KEYS=()
USERNAMES=()

# ============================
# LOGGING UTILITIES
# ============================
log_message() {
    local level="$1"
    local color="$2"
    local msg="$3"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - [$level] - $msg${NC}"
}

log_info() { log_message "INFO" "$BLUE" "$1"; }
log_success() { log_message "SUCCESS" "$GREEN" "$1"; }
log_warning() { log_message "WARNING" "$YELLOW" "$1"; }
log_error() { log_message "ERROR" "$RED" "$1"; }

handle_error() {
    log_error "$1"
    exit 1
}

cleanup() {
    log_info "Cleaning up temporary files..."
    rm -f server.key validation_output*.txt
}

# ============================
# VALIDATION CHECKS
# ============================
is_org_busy() {
    local alias="$1"
    local output_file="$2"

    # Check for queued tests
    log_info "Checking for queued tests in $alias..."
    local queued_count
    queued_count=$(sf data query \
        --query "SELECT COUNT() FROM ApexTestQueueItem WHERE Status IN ('Queued', 'Processing')" \
        --target-org "$alias" --json 2>/dev/null | jq -r '.result.totalSize' 2>/dev/null || echo 0)

    # Check for ongoing deployments
    log_info "Checking for ongoing deployments in $alias..."
    local ongoing_deployments
    ongoing_deployments=$(sf data query \
        --query "SELECT Id FROM MetadataDeployJob WHERE State IN ('Queued', 'InProgress')" \
        --target-org "$alias" --json 2>/dev/null | jq '.result.records | length' 2>/dev/null || echo 0)

    if [ "$queued_count" -gt 0 ] || [ "$ongoing_deployments" -gt 0 ]; then
        log_warning "Org $alias is busy (Tests: $queued_count, Deployments: $ongoing_deployments)"
        echo "Org $alias is busy with tests or deployments." > "$output_file"
        return 0 # Org is busy
    else
        return 1 # Org is not busy
    fi
}

# ============================
# VALIDATION ATTEMPT PER ORG
# ============================
validate_in_org() {
    local idx="$1"
    local targetAliasOrg="VAL$idx"
    local validation_output="validation_output$idx.txt"
    
    touch "$validation_output"
    chmod 666 "$validation_output"
    
    log_info "Attempting validation in $targetAliasOrg (${USERNAMES[idx-1]})"

    # JWT Authentication to Val org
    if ! sf org login jwt --client-id "${CONSUMER_KEYS[idx-1]}" --jwt-key-file server.key --username "${USERNAMES[idx-1]}" --alias "$targetAliasOrg" > /dev/null 2>&1; then
        log_error "Authentication failed for $targetAliasOrg"
        return 1  # Authentication failed
    fi
    
    log_success "Authentication successful for $targetAliasOrg"
    
    # Skip if org is busy
    if is_org_busy "$targetAliasOrg" "$validation_output"; then
        return 1  # Org is busy
    fi
    
    # Use manifest if available, otherwise deploy the whole directory
    local deploy_cmd
    if [ -f "./manifest/changed-components.xml" ]; then
        log_info "Using manifest for deployment validation..."
        deploy_cmd="sf project deploy validate --manifest ./manifest/changed-components.xml --target-org $targetAliasOrg -l RunLocalTests -w 30"
    else
        log_info "Using directory for deployment validation..."
        deploy_cmd="sf project deploy validate -d $FORCE_APP_PATH --target-org $targetAliasOrg -l RunLocalTests -w 30"
    fi
    
    # Run the validation command
    log_info "Starting validation in $targetAliasOrg..."
    $deploy_cmd > "$validation_output" 2>&1
    deploy_result=$?
    
    cat "$validation_output"
    
    # Check validation result
    if [ $deploy_result -eq 0 ]; then
        log_success "Validation successful in $targetAliasOrg"
        return 0  # Success
    else
        # Check for specific error messages
        if grep -iq "This test is already in the execution queue." "$validation_output" || \
           grep -iq "unable to obtain exclusive access" "$validation_output" || \
           grep -iq "cannot run more than" "$validation_output"; then
            log_warning "Tests are already running in $targetAliasOrg, marking as busy..."
            return 1  # Try next org
        else
            log_error "Validation failed in $targetAliasOrg due to errors"
            return 2  # Fatal error
        fi
    fi
}

main() {
    log_info "Starting validation process..."
    
    # Check for sufficient arguments (SERVER_KEY + 4 orgs × 2 params each = 9 args)
    if [ $# -lt 9 ]; then
        handle_error "Insufficient arguments provided. Expected 9, got $#."
    fi
    
    # Set server key
    SERVER_KEY=$1
    shift
    
    # Parse remaining arguments into arrays
    for ((i=0; i<4; i++)); do
        if [ $# -ge 2 ]; then
            CONSUMER_KEYS+=("$1")
            USERNAMES+=("$2")
            shift 2
        else
            break
        fi
    done
    
    # Extract server key
    log_info "Decoding server key..."
    base64 -d <<< "$SERVER_KEY" > server.key
    chmod 600 server.key
    
    # Try each validation org in sequence
    for ((idx=1; idx<=MAX_ATTEMPTS; idx++)); do
        if [ $idx -gt ${#CONSUMER_KEYS[@]} ]; then
            log_warning "No more validation orgs configured, stopping at org #$((idx-1))"
            break
        fi
        
        log_info "======================================"
        log_info "Attempting validation in organization #$idx"
        log_info "======================================"
        
        validate_in_org "$idx"
        result=$?
        
        if [ $result -eq 0 ]; then
            log_success "Validation successful in organization #$idx"
            exit 0  # Exit with success
        elif [ $result -eq 2 ]; then
            log_error "Fatal error in organization #$idx"
            exit 1  # Exit with failure
        else
            log_warning "Organization #$idx unavailable, trying next..."
        fi
    done
    
    handle_error "All validation orgs are busy or unavailable. Please retry later."
}

# Start the main function with all CLI args
main "$@"