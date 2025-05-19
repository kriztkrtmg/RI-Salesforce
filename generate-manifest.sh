#!/bin/bash
set -e

# ============================
# SCRIPT METADATA
# ============================
# Script: generate-manifest.sh
# Description: Generates a manifest file for Salesforce deployment based on changed files
#              between source and destination branches or current commit
# Usage:
# ./generate-manifest.sh [source_branch] [destination_branch] [deploy_all]
# Example:
# ./generate-manifest.sh feature-branch develop false
# ./generate-manifest.sh HEAD^ HEAD true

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
log_info() {
    echo -e "${BLUE}${BOLD}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}${BOLD}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}${BOLD}[ERROR]${NC} $1"
    exit 1
}

log_no_changes() {
    echo -e "${YELLOW}${BOLD}[NO CHANGES]${NC} $1"
    log_success "No deployment needed."
    exit $EXIT_NO_CHANGES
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
    
    # Sort files to ensure consistent output
    IFS=$'\n' sorted_files=($(sort <<<"${files[*]}"))
    unset IFS
    
    local current_dir=""
    for file in "${sorted_files[@]}"; do
        # Remove force-app/main prefix
        file=${file#force-app/main/}
        
        # Split path into directories and filename
        IFS='/' read -ra parts <<< "$file"
        local depth=${#parts[@]}
        
        # Print directories and file
        for ((i=0; i<depth; i++)); do
            local indent=""
            for ((j=0; j<i; j++)); do
                indent+="    "
            done
            
            if [ $i -eq $((depth-1)) ]; then
                # Last part (file)
                echo "${indent}└── ${parts[$i]}"
            else
                # Directory
                local dir="${parts[$i]}"
                if [ "$dir" != "$current_dir" ]; then
                    echo "${indent}└── ${dir}/"
                    current_dir="$dir"
                fi
            fi
        done
    done
    echo ""
}

# ============================
# MAIN SCRIPT
# ============================

# Check if deploy_all flag is provided
DEPLOY_ALL=${3:-false}

if [ "$DEPLOY_ALL" = "true" ]; then
    if [ -z "$(find "$FORCE_APP_PATH" -type f)" ]; then
        log_info "No files found in $FORCE_APP_PATH. Skipping manifest generation."
        log_success "No deployment needed."
        exit $EXIT_NO_CHANGES
    fi
    log_info "Deploying all files as per configuration"
    sf project generate manifest --source-dir "$FORCE_APP_PATH" --output-dir "$MANIFEST_DIR" --name changed-components

    # Print tree and count for all files
    all_files=$(find "$FORCE_APP_PATH" -type f)
    print_tree $all_files
    file_count=$(echo "$all_files" | grep -c .)
    log_info "Total files included in manifest: $file_count"

    log_success "Generated manifest for all files"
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

# Get list of changed files
CHANGED_FILES=$(git diff --name-only "$SOURCE_BRANCH" "$DEST_BRANCH" "$FORCE_APP_PATH")

if [ -n "$(echo "$CHANGED_FILES" | grep -v '^[[:space:]]*$')" ]; then
    # Create temporary directory for changed files
    mkdir -p "$TEMP_DIR"
    # Copy only changed files to temp directory
    for file in $CHANGED_FILES; do
        mkdir -p "$TEMP_DIR/$(dirname "$file")"
        cp "$file" "$TEMP_DIR/$file"
    done
    # Generate manifest from changed files
    sf project generate manifest --source-dir "$TEMP_DIR" --output-dir "$MANIFEST_DIR" --name changed-components

    # Print tree and count for changed files
    print_tree $CHANGED_FILES
    file_count=$(echo "$CHANGED_FILES" | grep -c .)
    log_info "Total files included in manifest: $file_count"

    # Cleanup
    cleanup

    log_success "Generated manifest for changed files"
else
    log_no_changes "No files changed in $FORCE_APP_PATH directory. Skipping deployment."
fi 