#!/bin/bash
set -e

# =============================================================================
# cleanupOldFlows.sh
# =============================================================================
# This script cleans up old inactive versions of flows in a Salesforce org.
# It keeps a specified number of most recent versions and deletes older ones.
#
# Usage:
#   ./cleanupOldFlows.sh <org_alias>
#
# Parameters:
#   org_alias    - The alias of the target org (e.g., DEVORG, QA, UAT)
#
# Examples:
#   # Clean up old flow versions in DEV org
#   ./cleanupOldFlows.sh DEVORG
#
# Features:
#   - Reads flow names from manifest/changed-components.xml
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
#   - Skips cleanup if no flows found in manifest
#   - Logs all actions with timestamps
# =============================================================================

# ============================
# CONFIGURATION
# ============================
KEEP_VERSIONS=25
MANIFEST="./manifest/changed-components.xml"
ORG_ALIAS=$1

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
if [ -z "$ORG_ALIAS" ]; then
    log_error "Organization alias is required. Please provide an alias as an argument."
    exit 1
fi

log_info "Checking for old flow versions in $ORG_ALIAS..."

if ! [ -f "$MANIFEST" ]; then
    log_warning "Manifest file not present. Skipping flow cleanup."
    exit 0
fi

log_info "📦 Installing required tools..."
apt-get update > /dev/null
apt-get install -y jq libxml2-utils > /dev/null

# Extract all flow names from the manifest
flows=$(xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and text()='Flow']/../*[local-name()='members']/text()" "$MANIFEST" 2>/dev/null | tr '\n' ' ')

if [ -z "$flows" ]; then
    log_success "No flows found in manifest. Nothing to clean up."
    exit 0
fi

# Convert space-separated list to comma-separated, single-quoted for SOQL
flow_list=$(printf "'%s'," $flows)
flow_list=${flow_list%,}  # Remove trailing comma

# Query all versions for all flows in one go, filtering for inactive versions
result=$(sf data query -q "SELECT DurableId, Status, LastModifiedDate, FlowDefinitionView.ApiName \
    FROM FlowVersionView \
    WHERE FlowDefinitionView.ApiName IN ($flow_list) \
    ORDER BY LastModifiedDate ASC" \
    --target-org "$ORG_ALIAS" --json)

# Check if result is empty
if [ -z "$result" ]; then
    log_success "No inactive flow versions found. Nothing to clean up."
    exit 0
else
    log_info "Found $(echo "$result" | jq -r '.result.totalSize') flow versions to inspect."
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
