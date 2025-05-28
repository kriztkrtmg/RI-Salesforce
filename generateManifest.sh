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
    
    log_info "Attempting to copy: $source_file to $target_file"
    
    # Debug: Print current directory and permissions
    log_info "Current directory: $(pwd)"
    log_info "Source file exists: $([ -f "$source_file" ] && echo "yes" || echo "no")"
    log_info "Source file permissions: $(ls -l "$source_file" 2>/dev/null || echo "Cannot read source file")"
    
    # Create target directory with verbose output
    log_info "Creating directory: $target_dir"
    if ! mkdir -p "$target_dir"; then
        log_error "Failed to create directory: $target_dir"
        return 1
    fi
    
    # Set directory permissions with verbose output
    log_info "Setting directory permissions: $target_dir"
    if ! chmod -R 755 "$target_dir"; then
        log_error "Failed to set permissions for directory: $target_dir"
        return 1
    fi
    
    if [ -f "$source_file" ]; then
        # Copy file with verbose output
        log_info "Copying file..."
        if ! cp -v "$source_file" "$target_file"; then
            log_error "Failed to copy file: $source_file to $target_file"
            return 1
        fi
        
        # Set file permissions with verbose output
        log_info "Setting file permissions..."
        if ! chmod 644 "$target_file"; then
            log_error "Failed to set permissions for file: $target_file"
            return 1
        fi
        
        # Verify the copy
        if [ ! -f "$target_file" ]; then
            log_error "Target file not found after copy: $target_file"
            return 1
        fi
        
        log_info "Successfully copied and set permissions for: $target_file"
        return 0
    else
        log_error "Source file does not exist: $source_file"
        return 1
    fi
}

# ============================
# MAIN SCRIPT EXECUTION
# ============================

# Add debug information about environment
log_info "Script started"
log_info "Current user: $(whoami)"
log_info "Current directory: $(pwd)"
log_info "Directory contents: $(ls -la)"
log_info "FORCE_APP_PATH: $FORCE_APP_PATH"
log_info "TEMP_DIR: $TEMP_DIR"
log_info "MANIFEST_DIR: $MANIFEST_DIR"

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
    if [ -f "$MANIFEST_FILE" ]; then
        log_success "Manifest for all files generated"
    else
        log_error "Manifest file was not created!"
    fi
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

# Get list of changed files - use while loop to handle filenames with spaces
CHANGED_FILES_ARRAY=()
while IFS= read -r -d '' file; do
    if [[ -n "$file" && -f "$file" ]]; then
        CHANGED_FILES_ARRAY+=("$file")
    fi
done < <(git diff --name-only -z "$SOURCE_REF"..."$DEST_BRANCH" -- "$FORCE_APP_PATH")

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
    
    copy_success_count=0
    copy_fail_count=0
    log_info "Starting to copy changed files to temporary directory"
    for file in "${CHANGED_FILES_ARRAY[@]}"; do
        log_info "Processing file: $file"
        if copy_file_to_temp "$file" "$TEMP_DIR/$file"; then
            ((copy_success_count++))
            log_info "Successfully copied file: $file"
        else
            ((copy_fail_count++))
            log_error "Failed to copy file: $file"
            exit 1
        fi
    done
    
    log_info "Copy operation complete. Success: $copy_success_count, Failed: $copy_fail_count"
    
    # Verify temp directory contents
    log_info "Contents of temporary directory:"
    find "$TEMP_DIR" -type f -exec ls -l {} \;
    
    if [ $copy_fail_count -gt 0 ]; then
        log_error "Failed to copy $copy_fail_count files."
        exit 1
    fi
    
    # Generate manifest from changed files
    log_info "Generating manifest for changed files"
    if ! sf project generate manifest --source-dir "$TEMP_DIR" --output-dir "$MANIFEST_DIR" --name changed-components > /dev/null; then
        log_error "Failed to generate manifest"
        exit 1
    fi

    # Check if the generated manifest includes ApexClass or ApexTrigger
    if xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and (text()='ApexClass' or text()='ApexTrigger')]" "$MANIFEST_FILE" 2>/dev/null | grep -q .; then
        if add_all_apex_to_manifest; then
            if [ -f "$MANIFEST_FILE" ]; then
                log_success "Manifest for changed files with all ApexClasses/Triggers generated."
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
    
    # Note: Temp directory is preserved for artifacts
    log_info "Temporary directory preserved at $TEMP_DIR for pipeline artifacts"
else
    log_success "No files changed in $FORCE_APP_PATH directory. Deployment should be skipped."
    cleanup # Ensure cleanup even if no changes
    exit $EXIT_NO_CHANGES
fi

# Final cleanup for the case where changes were found
cleanup