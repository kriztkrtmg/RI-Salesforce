#!/bin/bash
set -e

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

log_info "🧹 Checking for old flow versions in $ORG_ALIAS..."

if ! [ -f "$MANIFEST" ]; then
    log_warning "Manifest file not present. Skipping flow cleanup."
    exit 0
fi

# Extract all flow names from the manifest
flows=$(xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and text()='Flow']/../*[local-name()='members']/text()" "$MANIFEST" 2>/dev/null | tr '\n' ' ')

if [ -z "$flows" ]; then
    log_success "No flows found in manifest. Nothing to clean up."
    exit 0
fi

# Convert space-separated list to comma-separated for SOQL
flow_list=$(echo "$flows" | tr ' ' ',')
log_info "Processing $(echo "$flows" | wc -w) flows..."

# Query all versions for all flows in one go, filtering for inactive versions
result=$(sf data query -q "SELECT DurableId, Status, LastModifiedDate, FlowDefinitionView.ApiName \
    FROM FlowVersionView \
    WHERE FlowDefinitionView.ApiName IN ($flow_list) \
    AND Status != 'Active' \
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

log_info "Read $(echo "$result" | jq -r '.result.totalSize') inactive flow versions."

# Process each flow's versions
for flow_name in "${!flow_versions[@]}"; do
    versions=(${flow_versions[$flow_name]})
    total_versions=${#versions[@]}
    
    if [ "$total_versions" -gt "$KEEP_VERSIONS" ]; then
        delete_count=$(($total_versions - $KEEP_VERSIONS))
        log_warning "Deleting $delete_count old inactive versions of $flow_name..."
        
        # Delete oldest versions first
        for ((i=0; i<delete_count; i++)); do
            sf data delete record --use-tooling-api --sobject Flow --record-id "${versions[$i]}" --target-org  "$ORG_ALIAS" --json
            log_success "Deleted Flow version with DurableId: ${versions[$i]}"
        done
    else
        log_success "No old inactive flow versions to delete for $flow_name."
    fi
done
