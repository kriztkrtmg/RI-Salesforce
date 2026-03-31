#!/bin/bash
set -e

# =============================================================================
# generateManifest.sh
# =============================================================================
# This script generates a manifest file for Salesforce deployment based on files
# that need deployment, or for all files in the project when deploy_all is true.
#
# Usage:
#   ./generateManifest.sh [deploy_all]
#
# Parameters:
#   deploy_all         - Whether to deploy all files (true) or just changed ones (false)
#
# Examples:
#   # Generate manifest for changed files from diffGenerator.sh output
#   ./generateManifest.sh
#
#   # Generate manifest for all files in force-app/main
#   ./generateManifest.sh true
#
# Input:
#   - manifest/changed-files-deploy.txt (created by diffGenerator.sh)
#   - manifest/no-deployment-flag.txt (if no files need deployment)
#
# Output:
#   - Creates manifest/changed-components.xml
#   - Displays tree structure of changed files
#   - Shows total count of files included
#
# Notes:
#   - Requires diffGenerator.sh to run first (unless deploy_all=true)
#   - Uses sf CLI for manifest generation
#   - Creates temporary directory for processing changed files
#   - Cleans up temporary files after completion
#   - Skips manifest generation if no-deployment-flag.txt exists
# =============================================================================

# ============================
# CONFIGURATION
# ============================
FORCE_APP_PATH="force-app/main"
MANIFEST_DIR="./manifest"
TEMP_DIR="./temp-changes"
MANIFEST_FILE="$MANIFEST_DIR/changed-components.xml" # Define the full path for convenience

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

log_warning() {
    log_message "$YELLOW" "⚠️ - $1"
}

cleanup() {
    # Don't remove temp directory as it's needed for artifacts
    if [ -f "$MANIFEST_FILE".tmp ]; then
        rm "$MANIFEST_FILE".tmp
    fi
    if [ -d "$TEMP_DIR" ]; then
    rm -rf "$TEMP_DIR"
    fi
}

print_tree() {
    local files=("$@")
    log_info "Changed Files Structure:"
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

# Function to add ApexClass and ApexTrigger with '*' members to the manifest
add_all_apex_to_manifest() {
    log_info "Apex code detected. Modifying manifest to include all ApexClasses and ApexTriggers."

    # Remove any existing ApexClass or ApexTrigger <types> blocks (optional, but recommended)
    awk '
    BEGIN { skip=0 }
    /<types>/ { block=1; buffer=""; }
    block && /<name>ApexClass<\/name>/ { skip=1 }
    block && /<name>ApexTrigger<\/name>/ { skip=1 }
    block { buffer=buffer $0 "\n"; if (/<\/types>/) { block=0; if (!skip) printf "%s", buffer; skip=0; buffer=""; next } else { next } }
    { print }
    ' "$MANIFEST_FILE" > "$MANIFEST_FILE.tmp" && mv "$MANIFEST_FILE.tmp" "$MANIFEST_FILE"

    # Insert the ApexClass and ApexTrigger blocks before </Package>
    # Cross-platform sed (macOS and Linux)
    SED_INPLACE=(-i)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        SED_INPLACE=(-i '')
    fi

    sed "${SED_INPLACE[@]}" '/<\/Package>/i\
    <types>\
        <members>*</members>\
        <name>ApexClass</name>\
    </types>\
    <types>\
        <members>*</members>\
        <name>ApexTrigger</name>\
    </types>
    ' "$MANIFEST_FILE"
}

copy_file_to_temp() {
    local source_file="$1"
    local target_file="$2"
    local target_dir="$(dirname "$target_file")"

    # Create target directory with verbose output
    if ! mkdir -p "$target_dir"; then
        log_error "Failed to create directory: $target_dir"
        return 1
    fi

    # Set directory permissions with verbose output
    if ! chmod -R 755 "$target_dir"; then
        log_error "Failed to set permissions for directory: $target_dir"
        return 1
    fi

    if [ -f "$source_file" ]; then
        # Copy file with verbose output
        if ! cp "$source_file" "$target_file"; then
            log_error "Failed to copy file: $source_file to $target_file"
            return 1
        fi

        # Set file permissions with verbose output
        if ! chmod 644 "$target_file"; then
            log_error "Failed to set permissions for file: $target_file"
            return 1
        fi

        # Verify the copy
        if [ ! -f "$target_file" ]; then
            log_error "Target file not found after copy: $target_file"
            return 1
        fi

        return 0
    else
        log_error "Source file does not exist: $source_file"
        return 1
    fi
}

# Function to determine which deploy flag to use based on branch
get_deploy_flag() {
    local branch="$1"
    case "$branch" in
        release/qa-*)
            echo "$DEPLOY_ALL_FILES_QA"
            ;;
        "master")
            if [ "$DEPLOY_ALL_FILES_UAT" = "true" ] || [ "$DEPLOY_ALL_FILES_PROD" = "true" ]; then
                echo "true"
            else
                echo "false"
            fi
            ;;
        *)
            # For PRs and other branches, use PR flag
            echo "$DEPLOY_ALL_FILES_PR"
            ;;
    esac
}

# ============================
# MAIN SCRIPT EXECUTION
# ============================

# Handle parameters with defaults
# Usage: ./generateManifest.sh [deploy_all]
# If not provided, will use environment-specific deploy flags or check for deploy-all-flag.txt
if [ -n "$1" ]; then
    DEPLOY_ALL="$1"
elif [ -f "manifest/deploy-all-flag.txt" ]; then
    # Check for deploy-all flag created by diffGenerator.sh for branch deployments
    DEPLOY_ALL="true"
    log_info "Found deploy-all-flag.txt - deploying all files for branch deployment"
else
    DEPLOY_ALL="$(get_deploy_flag "${GITHUB_REF_NAME:-$BITBUCKET_BRANCH}")"
fi

if [ "$DEPLOY_ALL" = "true" ]; then
    if [ -z "$(find "$FORCE_APP_PATH" -type f)" ]; then
        log_info "No files found in $FORCE_APP_PATH. Skipping manifest generation."
        log_success "No deployment needed."
        # Create a flag file to indicate no deployment needed
        echo "NO_DEPLOYMENT_NEEDED" > "$MANIFEST_DIR/no-deployment-flag.txt"
        exit 0
    fi
    log_info "Generating manifest for all files"
    sf project generate manifest --source-dir "$FORCE_APP_PATH" --output-dir "$MANIFEST_DIR" --name changed-components > /dev/null

    # Print count for all files
    all_files=$(find "$FORCE_APP_PATH" -type f)
    file_count=$(echo "$all_files" | grep -c .)
    log_info "Total files included in manifest: $file_count"
    if [ -f "$MANIFEST_FILE" ]; then
        log_success "Manifest for all files generated"
    else
        log_error "Manifest file was not created!"
    fi
    exit 0
fi

# Create manifest directory
mkdir -p "$MANIFEST_DIR"

{
    # Check if we should skip manifest generation
    if [ -f "manifest/no-deployment-flag.txt" ]; then
        log_info "No files need deployment. Skipping manifest generation."
        exit 0
    fi

    # Check if we have the changed files list from diffGenerator.sh
    if [ -f "manifest/changed-files-deploy.txt" ]; then
        log_info "Reading changed files from diffGenerator.sh output..."
        CHANGED_FILES_LIST=$(cat "manifest/changed-files-deploy.txt")

        if [ -z "$CHANGED_FILES_LIST" ]; then
            log_success "No files changed in $FORCE_APP_PATH directory. Deployment should be skipped."
            echo "NO_DEPLOYMENT_NEEDED" > "$MANIFEST_DIR/no-deployment-flag.txt"
            cleanup
            exit 0
        fi

        # Convert space-separated string to array
        CHANGED_FILES_ARRAY=()
        for file in $CHANGED_FILES_LIST; do
            if [[ -n "$file" && -f "$file" ]]; then
                CHANGED_FILES_ARRAY+=("$file")
            fi
        done

        if [ ${#CHANGED_FILES_ARRAY[@]} -gt 0 ]; then
            log_info "Files found to be included in the manifest."
        else
            log_success "No eligible files found in diffGenerator output after validation."
        fi
    else
        log_error "Changed files list not found. Make sure diffGenerator.sh runs before generateManifest.sh"
        exit 1
    fi
}

if [ ${#CHANGED_FILES_ARRAY[@]} -gt 0 ]; then
    # Print tree and count for changed files
    print_tree "${CHANGED_FILES_ARRAY[@]}"
    file_count=${#CHANGED_FILES_ARRAY[@]}
    log_info "Total files in original delta: $file_count"

    # Create temporary directory for changed files
    log_info "Creating temporary directory: $TEMP_DIR"
    if ! mkdir -p "$TEMP_DIR"; then
        log_error "Failed to create temporary directory"
        exit 1
    fi

    log_info "Setting temporary directory permissions"
    if ! chmod -R 755 "$TEMP_DIR"; then
        log_error "Failed to set temporary directory permissions"
        exit 1
    fi

    # log_info "Starting to copy changed files to temporary directory"
    for file in "${CHANGED_FILES_ARRAY[@]}"; do
        if ! copy_file_to_temp "$file" "$TEMP_DIR/$file"; then
            log_error "Failed to copy file: $file"
            exit 1
        fi
    done

    # Generate manifest from changed files
    log_info "Generating manifest for changed files"
    if ! sf project generate manifest --source-dir "$TEMP_DIR" --output-dir "$MANIFEST_DIR" --name changed-components > /dev/null; then
        log_error "Failed to generate manifest"
        exit 1
    fi

    # Check if the generated manifest includes ApexClass or ApexTrigger
    apex_or_trigger_found=false
    for file in "${CHANGED_FILES_ARRAY[@]}"; do
        if [[ "$file" == *.cls || "$file" == *.trigger ]]; then
            apex_or_trigger_found=true
            break
        fi
    done

    if $apex_or_trigger_found; then
        if add_all_apex_to_manifest; then
            if [ -f "$MANIFEST_FILE" ]; then
                log_success "Manifest updated for changed files with all ApexClasses/Triggers generated."
            else
                log_error "Manifest file was not created!"
            fi
        else
            log_error "Failed to add ApexClass/Trigger to manifest."
            exit 1
        fi
    else
        log_success "No ApexClasses or ApexTriggers found in changed files. Manifest for only the changed files generated."
    fi
    log_info "Manifest file contents:"
    cat "$MANIFEST_FILE"

else
    log_success "No files changed in $FORCE_APP_PATH directory. Deployment should be skipped."
    # Create a flag file to indicate no deployment needed
    echo "NO_DEPLOYMENT_NEEDED" > "$MANIFEST_DIR/no-deployment-flag.txt"
    cleanup # Ensure cleanup even if no changes
    exit 0
fi

# Final cleanup for the case where changes were found
cleanup