#!/bin/bash
set -e

# =============================================================================
# generateManifest.sh
# =============================================================================
# This script generates a manifest file for Salesforce deployment based on changed
# files between source and destination branches or for all files in the project.
#
# Usage:
#   ./generateManifest.sh [source_branch] [destination_branch] [deploy_all]
#
# Parameters:
#   source_branch      - Source branch or commit to compare from
#                        Can be a branch name, HEAD, HEAD^, or commit hash
#   destination_branch - Destination branch or commit to compare to
#   deploy_all         - Whether to deploy all files (true) or just changed ones (false)
#
# Examples:
#   # Generate manifest for files changed between develop and feature branch
#   ./generateManifest.sh develop feature-branch false
#
#   # Generate manifest for files changed in last commit
#   ./generateManifest.sh HEAD^ HEAD false
#
#   # Generate manifest for all files in force-app/main
#   ./generateManifest.sh HEAD HEAD true
#
# Output:
#   - Creates manifest/changed-components.xml
#   - Displays tree structure of changed files
#   - Shows total count of files included
#
# Notes:
#   - Requires git to be initialized in the repository
#   - Uses sf CLI for manifest generation
#   - Creates temporary directory for processing changed files
#   - Cleans up temporary files after completion
# =============================================================================

# ============================
# CONFIGURATION
# ============================
FORCE_APP_PATH="force-app/main"
MANIFEST_DIR="./manifest"
TEMP_DIR="./temp-changes"

# ============================
# COLOR SETTINGS
# ============================
NC="\033[0m"   # No Color / Reset
BOLD="\033[1m" # Bold
BLUE="\033[0;34m"
GREEN="\033[0;32m"
RED="\033[0;31m"
YELLOW="\033[0;33m"

# ============================
# EXIT CODES
# ============================
EXIT_NO_CHANGES=10

# ============================
# FUNCTIONS
# ============================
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

log_error() {
    log_message "$RED" "❌ - $1"
    exit 1
}

cleanup() {
    if [ -d "$TEMP_DIR" ]; then
        rm -rf "$TEMP_DIR"
        log_info "Cleaned up temporary directory"
    fi
}

print_tree() {
    local files=("$@")
    echo -e "\n${BOLD}Changed Files Structure:${NC}"
    echo "└── force-app/main"

    # Remove the force-app/main/ prefix and sort
    local rel_files=()
    for file in "${files[@]}"; do
        # Skip empty or malformed paths
        [[ -z "$file" || "$file" != force-app/main/* ]] && continue
        rel_files+=("${file#force-app/main/}")
    done
    IFS=$'\n' sorted=($(printf "%s\n" "${rel_files[@]}" | sort))
    unset IFS

    local prev_path=""
    for file in "${sorted[@]}"; do
        IFS='/' read -ra parts <<< "$file"
        local indent="    "
        local path=""
        for ((i=0; i<${#parts[@]}-1; i++)); do
            path+="${parts[i]}/"
            if [[ "$prev_path" != *"$path"* ]]; then
                echo "${indent}└── ${parts[i]}/"
                indent+="    "
            else
                indent+="    "
            fi
        done
        echo "${indent}└── ${parts[${#parts[@]}-1]}"
        prev_path="$file"
    done
    echo ""
}

# ============================
# MAIN SCRIPT
# ============================

# Only skip for develop, qa, or uat branches if the corresponding variable is true
if [[ "$BITBUCKET_BRANCH" == "develop" && "$DEPLOY_ALL_FILES_DEV" == "true" ]]; then
    log_success "Skipping manifest generation for develop as DEPLOY_ALL_FILES_DEV is true."
    exit 0
elif [[ "$BITBUCKET_BRANCH" == "qa" && "$DEPLOY_ALL_FILES_QA" == "true" ]]; then
    log_success "Skipping manifest generation for qa as DEPLOY_ALL_FILES_QA is true."
    exit 0
elif [[ "$BITBUCKET_BRANCH" == "uat" && "$DEPLOY_ALL_FILES_UAT" == "true" ]]; then
    log_success "Skipping manifest generation for uat as DEPLOY_ALL_FILES_UAT is true."
    exit 0
fi

# Check if deploy_all flag is provided
DEPLOY_ALL=${3:-false}

if [ "$DEPLOY_ALL" = "true" ]; then
    if [ -z "$(find "$FORCE_APP_PATH" -type f)" ]; then
        log_info "No files found in $FORCE_APP_PATH. Skipping manifest generation."
        log_success "No deployment needed."
        exit $EXIT_NO_CHANGES
    fi
    log_info "Generating manifest for all files"
    sf project generate manifest --source-dir "$FORCE_APP_PATH" --output-dir "$MANIFEST_DIR" --name changed-components > /dev/null

    # Print count for all files
    all_files=$(find "$FORCE_APP_PATH" -type f)
    file_count=$(echo "$all_files" | grep -c .)
    log_info "Total files included in manifest: $file_count"
    log_success "Manifest for all files generated"
    exit 0
fi

# Create manifest directory
mkdir -p "$MANIFEST_DIR"

# Get source and destination branches
SOURCE_BRANCH=$1
DEST_BRANCH=$2

if [ -z "$SOURCE_BRANCH" ] || [ -z "$DEST_BRANCH" ]; then
    log_error "Source and destination branches are required"
fi

log_info "Finding changed files between $SOURCE_BRANCH and $DEST_BRANCH..."

# Determine the correct ref for SOURCE_BRANCH
if [[ "$SOURCE_BRANCH" =~ ^HEAD$ || "$SOURCE_BRANCH" =~ ^HEAD\^$ || "$SOURCE_BRANCH" =~ ^[0-9a-fA-F]{7,40}$ ]]; then
    SOURCE_REF="$SOURCE_BRANCH"
else
    SOURCE_REF="origin/$SOURCE_BRANCH"
fi

# Get list of changed files
CHANGED_FILES=$(git diff --name-only $SOURCE_REF...$DEST_BRANCH "$FORCE_APP_PATH")

if [ -n "$(echo "$CHANGED_FILES" | grep -v '^[[:space:]]*$')" ]; then
    # Create temporary directory for changed files
    mkdir -p "$TEMP_DIR"
    # Copy only changed files to temp directory
    for file in $CHANGED_FILES; do
        mkdir -p "$TEMP_DIR/$(dirname "$file")"
        cp "$file" "$TEMP_DIR/$file"
    done
    # Generate manifest from changed files
    log_info "Generating manifest for changed files"
    sf project generate manifest --source-dir "$TEMP_DIR" --output-dir "$MANIFEST_DIR" --name changed-components > /dev/null

    # Print tree and count for changed files
    print_tree $CHANGED_FILES
    file_count=$(echo "$CHANGED_FILES" | grep -c .)
    log_info "Total files included in manifest: $file_count"

    # Cleanup
    cleanup
    log_success "Manifest for changed files generated"
else
    log_success "No files changed in $FORCE_APP_PATH directory. Skipping deployment."
fi 