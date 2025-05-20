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

log_info() {
    echo -e "${BLUE}${BOLD}[INFO]${NC} $1"
}
log_success() {
    echo -e "${GREEN}${BOLD}[SUCCESS] $1${NC}"
}
log_warning() {
    echo -e "${YELLOW}${BOLD}[WARNING] $1${NC}"
}
log_error() {
    echo -e "${RED}${BOLD}[ERROR] $1${NC}"
    exit 1
}

# ============================
# MAIN LOGIC
# ============================
if [ -z "$ORG_ALIAS" ]; then
    log_error "Organization alias is required. Please provide an alias as an argument."
    exit 1
fi

log_warning "🧹 Cleaning up old flow versions in $ORG_ALIAS..."

if ! [ -f "$MANIFEST" ]; then
    log_info "Manifest file not present. Skipping flow cleanup."
    exit 0
fi

# Extract all flow names from the manifest
flows=$(xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and text()='Flow']/../*[local-name()='members']/text()" "$MANIFEST" 2>/dev/null | tr '\n' ' ')

if [ -z "$flows" ]; then
    log_info "No flows found in manifest. Nothing to clean up."
    exit 0
fi

for FLOW_NAME in $flows; do
    # log_info "Checking flow: $FLOW_NAME"
    # Query all versions for this flow, sorted by LastModifiedDate ascending (oldest first)
    result=$(sf data query -q "SELECT DurableId, LastModifiedDate, Status, FlowDefinitionViewId FROM FlowVersionView WHERE FlowDefinitionView.ApiName = '$FLOW_NAME' ORDER BY LastModifiedDate ASC" --target-org "$ORG_ALIAS" --json)
    total_versions=$(echo "$result" | jq '.result.records | length')

    if [ "$total_versions" -gt "$KEEP_VERSIONS" ]; then
        # Get all inactive version DurableIds, sorted oldest first
        ids_to_delete=($(echo "$result" | jq -r '.result.records[] | select(.Status != "Active") | .DurableId'))
        delete_count=$(($total_versions - $KEEP_VERSIONS))
        # Only delete up to the number of inactive versions available
        if [ "$delete_count" -gt "${#ids_to_delete[@]}" ]; then
            delete_count="${#ids_to_delete[@]}"
        fi
        log_warning "Deleting $delete_count old inactive versions of $FLOW_NAME..."
        for ((i=0; i<delete_count; i++)); do
            sf data delete record --use-tooling-api --sobject  Flow --record-id "${ids_to_delete[$i]}" -o "$ORG_ALIAS" --json
            log_success "Deleted Flow version with DurableId: ${ids_to_delete[$i]}"
        done
    else
        log_info "No old inactive flow versions to delete for $FLOW_NAME."
    fi
done
