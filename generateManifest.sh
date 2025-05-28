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
    if [ -d "$TEMP_DIR" ]; then
        rm -rf "$TEMP_DIR"
        log_info "Cleaned up temporary directory"
    fi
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

get_meta_extension() {
    local file="$1"
    local extension="${file##*.}"
    
    case "$extension" in
        "cls") echo ".cls-meta.xml" ;;
        "trigger") echo ".trigger-meta.xml" ;;
        "page") echo ".page-meta.xml" ;;
        "component") echo ".component-meta.xml" ;;
        "object") echo ".object-meta.xml" ;;
        "flexipage") echo ".flexipage-meta.xml" ;;
        "permission") echo ".permissionset-meta.xml" ;;
        "field-meta") echo ".field-meta.xml" ;;
        "cmp"|"css"|"js"|"evt"|"intf"|"tokens"|"design"|"auradoc"|"svg") 
            if [[ "$file" =~ /aura/ ]]; then
                echo ".cmp-meta.xml"
            elif [[ "$file" =~ /lwc/ ]]; then
                echo ".js-meta.xml"
            else
                echo ""
            fi ;;
        "html") 
            if [[ "$file" =~ /lwc/ ]]; then
                echo ".js-meta.xml"
            else
                echo ""
            fi ;;
        "resource") echo ".resource-meta.xml" ;;
        "email") echo ".email-meta.xml" ;;
        "report") echo ".report-meta.xml" ;;
        "dashboard") echo ".dashboard-meta.xml" ;;
        "flow") echo ".flow-meta.xml" ;;
        "labels") echo ".labels-meta.xml" ;;
        "png"|"jpg"|"jpeg"|"gif"|"pdf"|"doc"|"docx"|"xls"|"xlsx"|"ppt"|"pptx")
            if [[ "$file" =~ /documents/ ]]; then
                echo "-meta.xml"
            else
                echo ""
            fi ;;
        *) echo "" ;;
    esac
}

get_meta_file_path() {
    local source_file="$1"
    local meta_extension="$2"

    if [[ "$source_file" =~ /aura/ && "$meta_extension" == ".cmp-meta.xml" ]]; then
        local bundle_dir
        bundle_dir=$(dirname "$source_file")
        local bundle_name
        bundle_name=$(basename "$bundle_dir")
        echo "$bundle_dir/${bundle_name}.cmp-meta.xml"
    elif [[ "$source_file" =~ /lwc/ && "$meta_extension" == ".js-meta.xml" ]]; then
        local bundle_dir
        bundle_dir=$(dirname "$source_file")
        local bundle_name
        bundle_name=$(basename "$bundle_dir")
        echo "$bundle_dir/${bundle_name}.js-meta.xml"
    elif [[ "$meta_extension" == "-meta.xml" ]]; then
        local base_name="${source_file%.*}"
        echo "${base_name}${meta_extension}"
    elif [[ "$meta_extension" == ".cls-meta.xml" || "$meta_extension" == ".trigger-meta.xml" || "$meta_extension" == ".page-meta.xml" || "$meta_extension" == ".component-meta.xml" ]]; then
        local base_name="${source_file%.*}"
        echo "${base_name}${meta_extension}"
    else
        echo "${source_file}${meta_extension}"
    fi
}

copy_file_with_dependencies() {
    local source_file="$1"
    local target_file="$2"
    local target_dir="$(dirname "$target_file")"
    
    # mkdir -p "$target_dir"
    mkdir -p "$target_dir" || {
        log_error "Failed to create directory: $target_dir"
        return 1
    }
    chmod -R 755 "$target_dir"
    
    if [ -f "$source_file" ]; then
        cp "$source_file" "$target_file" || {
            log_error "Failed to copy file: $source_file to $target_file"
            return 1
        }
        chmod 644 "$target_file" || {
            log_error "Failed to set permissions for file: $target_file"
            return 1
        }
        
        local meta_extension=$(get_meta_extension "$source_file")        
        
        if [ -n "$meta_extension" ]; then
            local source_meta=$(get_meta_file_path "$source_file" "$meta_extension")
            
            if [ -f "$source_meta" ]; then
                local target_meta
                if [[ "$source_meta" =~ /aura/ || "$source_meta" =~ /lwc/ ]]; then
                    target_meta="$TEMP_DIR/$source_meta"
                else
                    target_meta=$(get_meta_file_path "$target_file" "$meta_extension")
                fi
                
                mkdir -p "$(dirname "$target_meta")" || {
                    log_error "Failed to create directory: $(dirname "$target_meta")"
                    return 1
                }
                chmod -R 755 "$(dirname "$target_meta")"
                
                cp "$source_file" "$target_file" || {
                    log_error "Failed to copy file: $source_file to $target_file"
                    return 1
                }

                chmod 644 "$target_file" || {
                    log_error "Failed to set permissions for file: $target_file"
                    return 1
                }
            else
                log_error "Required meta file missing: $source_meta"
                return 1
            }
            
            # Only generate cls-meta.xml files, copy others if they exist
            if [[ "$meta_extension" == ".cls-meta.xml" ]]; then
                local meta_content="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<ApexClass xmlns=\"http://soap.sforce.com/2006/04/metadata\">
    <apiVersion>60.0</apiVersion>
    <status>Active</status>
</ApexClass>"
                echo "$meta_content" > "$target_meta" || {
                    log_error "Failed to create meta file: $target_meta"
                    return 1
                }
                chmod 644 "$target_meta" || {
                    log_error "Failed to set permissions for meta file: $target_meta"
                    return 1
                }
            elif [ -f "$source_meta" ]; then
                cp "$source_meta" "$target_meta" || {
                    log_error "Failed to copy meta file: $source_meta to $target_meta"
                    return 1
                }
                chmod 644 "$target_meta" || {
                    log_error "Failed to set permissions for meta file: $target_meta"
                    return 1
                }
                # log_info "Copied meta file: $source_meta to $target_meta"
            else
                log_warning "Meta file not found: $source_meta"
            fi
        fi
        
        return 0
    else
        log_error "Source file does not exist: $source_file"
        return 1
    fi
}

# ============================
# MAIN SCRIPT EXECUTION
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
    mkdir -p "$TEMP_DIR"
    
    copy_success_count=0
    copy_fail_count=0
    log_info "Copying changed files to temporary directory"

    for file in "${CHANGED_FILES_ARRAY[@]}"; do
        if copy_file_with_dependencies "$file" "$TEMP_DIR/$file"; then
            ((copy_success_count++))
        else
            ((copy_fail_count++))
        fi
    done
    log_info "Copied $copy_success_count files to temporary directory"
    
    if [ $copy_fail_count -gt 0 ]; then
        log_error "Failed to copy $copy_fail_count files."
        exit 1
    fi
    
    # Generate manifest from changed files
    log_info "Generating manifest for changed files"
    sf project generate manifest --source-dir "$TEMP_DIR" --output-dir "$MANIFEST_DIR" --name changed-components > /dev/null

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
    
else
    log_success "No files changed in $FORCE_APP_PATH directory. Deployment should be skipped."
    cleanup # Ensure cleanup even if no changes
    exit $EXIT_NO_CHANGES
fi

# Final cleanup for the case where changes were found
cleanup