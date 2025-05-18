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

# Default values
SERVER_KEY=""
CONSUMERKEY_VAL2=""
USERNAME_VAL2=""
CONSUMERKEY_VAL3=""
USERNAME_VAL3=""
CONSUMERKEY_VAL4=""
USERNAME_VAL4=""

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
    rm -f server.key validation_output*.txt
}

# ============================
# VALIDATION CHECKS
# ============================

# Returns true if tests are already queued or processing
is_test_queue_busy() {
    local alias="$1"

    log_info "Checking for queued tests in $alias..."
    local queued_count
    queued_count=$(sf data query \
        --query "SELECT COUNT() FROM ApexTestQueueItem WHERE Status IN ('Queued', 'Processing')" \
        --target-org "$alias" --json | jq -r '.result.totalSize' 2>/dev/null || echo 0)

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
        --query "SELECT Id FROM MetadataDeployJob WHERE State IN ('Queued', 'InProgress')" \
        --target-org "$alias" --json | jq '.result.records | length' 2>/dev/null || echo 0)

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

# Authenticate and validate deployment in a specific org
authenticate_and_validate() {
    local counter="$1"
    local consumerkey=""
    local username=""
    
    if [[ $counter -eq 2 ]]; then
        consumerkey=$CONSUMERKEY_VAL2
        username=$USERNAME_VAL2
    elif [[ $counter -eq 3 ]]; then
        consumerkey=$CONSUMERKEY_VAL3
        username=$USERNAME_VAL3
    elif [[ $counter -eq 4 ]]; then
        consumerkey=$CONSUMERKEY_VAL4
        username=$USERNAME_VAL4
    fi
    
    local targetAliasOrg="VAL$counter"
    local validation_output="validation_output$counter.txt"
    touch "$validation_output"
    chmod 666 "$validation_output"
    
    log_info "Preserving the validation output from $targetAliasOrg into -> $validation_output"

    # Decode the server key
    log_info "Decoding server key..."
    base64 -d <<< "$SERVER_KEY" > server.key
    chmod 666 server.key
    
    # JWT Authentication to Val org
    log_info "Authenticating to $targetAliasOrg..."
    if ! sf org login jwt --client-id "$consumerkey" --jwt-key-file server.key --username "$username" --alias "$targetAliasOrg" > /dev/null 2>&1; then
        log_error "Authentication failed for $targetAliasOrg"
        return 1  # Return 1 to try next org
    fi
    
    log_success "Authentication successful for $targetAliasOrg"
    
    # Skip if test queue or deployment is busy
    is_test_queue_busy "$targetAliasOrg" && return 1
    is_deployment_in_progress "$targetAliasOrg" && return 1
    
    # Validate deployment with tests in one command
    log_info "Starting validation with tests in $targetAliasOrg..."
    sf project deploy validate -d "$FORCE_APP_PATH" --target-org "$targetAliasOrg" -l RunLocalTests -w 30 > "$validation_output" 2>&1
    deploy_result=$?
    
    cat "$validation_output"
    
    # Check if the command succeeded  
    if [ $deploy_result -eq 0 ]; then
        log_success "Validation successful in $targetAliasOrg"
        return 0  # Success - will be handled in main loop
    else
        log_error "Validation failed in $targetAliasOrg"
        
        # Check for tests already running
        if grep -iq "This test is already in the execution queue." "$validation_output"; then
            log_warning "Tests are already running in this org, trying next org..."
            return 1  # Try next org
        else
            log_error "Deployment validation failed due to errors, stopping pipeline"
            return 2  # Fatal error - will be handled in main loop
        fi
    fi
}

main() {
    log_info "Starting validation process..."
    
    # Check for sufficient arguments
    if [ $# -lt 7 ]; then
        handle_error "Insufficient arguments provided. Please pass at least 7 arguments."
    fi
    
    # Set parameters from command line arguments
    SERVER_KEY=$1
    CONSUMERKEY_VAL2=$2
    USERNAME_VAL2=$3
    CONSUMERKEY_VAL3=$4
    USERNAME_VAL3=$5
    CONSUMERKEY_VAL4=$6
    USERNAME_VAL4=$7
    
    # Initialize the counter variable
    counter=2
    
    # Try each validation org in sequence
    while [[ $counter -le 4 ]]; do
        log_info "======================================"
        log_info "Attempting validation in organization #$counter"
        log_info "======================================"
        
        authenticate_and_validate "$counter"
        result=$?
        
        if [ $result -eq 0 ]; then
            log_success "Validation successful in organization #$counter"
            exit 0  # Exit with success
        elif [ $result -eq 2 ]; then
            log_error "Fatal error in organization #$counter"
            exit 1  # Exit with failure
        else
            log_warning "Moving to next organization..."
            ((counter++))
        fi
    done
    
    handle_error "All validation orgs are busy or unavailable. Please retry later."
}

# Start the main function with all CLI args
main "$@"