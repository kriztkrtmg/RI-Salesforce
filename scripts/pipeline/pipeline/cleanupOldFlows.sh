#!/bin/bash
set -e

# =============================================================================
# cleanupOldFlows.sh
# =============================================================================
# This script cleans up old inactive versions of flows in a Salesforce org.
# It keeps a specified number of most recent versions and deletes older ones.
#
# Usage:
#   ./cleanupOldFlows.sh <branch>
#
# Parameters:
#   branch       - The branch name (e.g., release/qa-*, master, or PR branch)
#
# Examples:
#   # Clean up old flow versions based on branch
#   ./cleanupOldFlows.sh release/qa-amardeep/1.0.0
#
# Features:
#   - Queries ALL flows in the target org
#   - Keeps the most recent 25 versions of each flow by default
#   - Only deletes inactive versions
#   - Preserves active versions
#
# Requirements:
#   - sf CLI installed and authenticated
#   - jq for JSON processing
#   - libxml2-utils for XML processing
#
# Notes:
#   - Script will install required tools if not present
#   - Queries all flows in the target org
#   - Logs all actions with timestamps
# =============================================================================

# ============================
# CONFIGURATION
# ============================
KEEP_VERSIONS=25
BRANCH=$1

# Map branch to org alias
case "$BRANCH" in
    master|develop)
        ORG_ALIAS="DEVORG"
        ;;
    release/qa-amardeep/*)
        ORG_ALIAS="qastagea"
        ;;
    release/qa-bijaya/*)
        ORG_ALIAS="qastageb"
        ;;
    release/qa-dipika/*)
        ORG_ALIAS="qastaged"
        ;;
    release/qa-monika/*)
        ORG_ALIAS="qastagem"
        ;;
    production)
        ORG_ALIAS="PROD"
        ;;
    *)
        ORG_ALIAS="PR"
        ;;
esac

# ============================
# COLOR LOGGING
# ============================
NC="\033[0m"
BOLD="\033[1m"
BLUE="\033[0;34m"
GREEN="\033[0;32m"
RED="\033[0;31m"
YELLOW="\033[0;33m"

log_message() {
    local color="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - $msg${NC}"
}

log_info() {
    log_message "$BLUE" "ⓘ - $1"
}
log_success() {
    log_message "$GREEN" "✅ - $1"
}
log_warning() {
    log_message "$YELLOW" "⚠️ - $1"
}
log_error() {
    log_message "$RED" "❌ - $1"
    exit 1
}

# ============================
# MAIN LOGIC
# ============================
if [ -z "$BRANCH" ]; then
    log_error "Branch is required. Usage: $0 <branch>"
    exit 1
fi

log_info "Checking for old flow versions in $ORG_ALIAS..."

# Extract server key for authentication
log_info "🔑 Extracting server key..."
base64 -d <<< $SERVER_KEY > server.key
chmod 600 server.key

# Authenticate to the org based on branch
log_info "🔐 Authenticating to $ORG_ALIAS..."
case "$BRANCH" in
    master|develop)
        sfdx force:auth:jwt:grant --client-id $CONSUMERKEY_DEV --jwt-key-file server.key --username $USERNAME_DEV --alias $ORG_ALIAS
        ;;
    release/qa-amardeep/*)
        sfdx force:auth:jwt:grant --client-id $CONSUMERKEY_QA_STAGE_A --jwt-key-file server.key --username $USERNAME_QA_STAGE_A --alias $ORG_ALIAS
        ;;
    release/qa-bijaya/*)
        sfdx force:auth:jwt:grant --client-id $CONSUMERKEY_QA_STAGE_B --jwt-key-file server.key --username $USERNAME_QA_STAGE_B --alias $ORG_ALIAS
        ;;
    release/qa-dipika/*)
        sfdx force:auth:jwt:grant --client-id $CONSUMERKEY_QA_STAGE_D --jwt-key-file server.key --username $USERNAME_QA_STAGE_D --alias $ORG_ALIAS
        ;;
    release/qa-monika/*)
        sfdx force:auth:jwt:grant --client-id $CONSUMERKEY_QA_STAGE_M --jwt-key-file server.key --username $USERNAME_QA_STAGE_M --alias $ORG_ALIAS
        ;;
    production)
        sfdx force:auth:jwt:grant --client-id $CONSUMERKEY_PROD --jwt-key-file server.key --username $USERNAME_PROD --alias $ORG_ALIAS
        ;;
    *)
        sfdx force:auth:jwt:grant --client-id $CONSUMERKEY_VAL --jwt-key-file server.key --username $USERNAME_VAL --alias $ORG_ALIAS
        ;;
esac

log_info "📦 Installing required tools..."
apt-get update > /dev/null
apt-get install -y jq > /dev/null

# First, get all flow definitions
log_info "Getting all flow definitions..."
flow_definitions=$(sf data query -q "SELECT Id, ApiName FROM FlowDefinitionView" --target-org "$ORG_ALIAS" --json)

if [ -z "$flow_definitions" ] || [ "$(echo "$flow_definitions" | jq -r '.result.totalSize')" -eq 0 ]; then
    log_success "No flows found in org. Nothing to clean up."
    exit 0
fi

# Extract flow definition IDs
flow_ids=$(echo "$flow_definitions" | jq -r '.result.records[].Id' | sed "s/^/'/; s/$/'/" | tr '\n' ',' | sed 's/,$//')

log_info "Found $(echo "$flow_definitions" | jq -r '.result.totalSize') flows. Checking versions..."

# Query all flow versions for all flows, filtering for inactive versions
result=$(timeout 300 sf data query -q "SELECT DurableId, Status, LastModifiedDate, FlowDefinitionView.ApiName \
    FROM FlowVersionView \
    WHERE FlowDefinitionViewId IN ($flow_ids) AND Status != 'Active' \
    ORDER BY LastModifiedDate ASC" \
    --target-org "$ORG_ALIAS" --json 2>&1)

if [ $? -eq 124 ]; then
    log_error "Query timed out after 5 minutes. Too many flows to process."
    exit 1
fi

log_info "Query completed. Checking results..."

# Check if result is empty
if [ -z "$result" ]; then
    log_success "No inactive flow versions found. Nothing to clean up."
    exit 0
else
    flow_version_count=$(echo "$result" | jq -r '.result.totalSize')
    log_info "Found $flow_version_count flow versions to inspect."
fi

# Group versions by flow name
declare -A flow_versions
while IFS= read -r line; do
    status=$(echo "$line" | jq -r '.Status')
    if [ "$status" == "Active" ]; then
        continue
    fi
    flow_name=$(echo "$line" | jq -r '.FlowDefinitionView.ApiName')
    durable_id=$(echo "$line" | jq -r '.DurableId')
    flow_versions[$flow_name]+="$durable_id "
done < <(echo "$result" | jq -c '.result.records[]')

# Process each flow's versions
for flow_name in "${!flow_versions[@]}"; do
    versions=(${flow_versions[$flow_name]})
    total_versions=${#versions[@]}

    if [ "$total_versions" -gt "$KEEP_VERSIONS" ]; then
        delete_count=$(($total_versions - $KEEP_VERSIONS))
        log_warning "Deleting $delete_count old inactive versions of $flow_name..."

        # Delete oldest versions first
        for ((i=0; i<delete_count; i++)); do
            sf data delete record --use-tooling-api --sobject Flow --record-id "${versions[$i]}" --target-org "$ORG_ALIAS" --json > /dev/null
            log_info "Deleted Flow version of $flow_name with DurableId: ${versions[$i]}"
        done
    fi
done
log_success "Flow cleanup completed."
