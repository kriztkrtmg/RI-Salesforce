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

# Function to add ApexClass and ApexTrigger with '*' members to the manifest
add_all_apex_to_manifest() {
    log_info "Apex code detected. Modifying manifest to include all ApexClass and ApexTrigger."

    # Use awk to insert <types><members>*</members><name>ApexClass</name></types>
    # and <types><members>*</members><name>ApexTrigger</name></types>
    # ensuring they are only added if not already present.
    # We'll use a temp file to build the new XML
    local temp_manifest="${MANIFEST_FILE}.tmp"
    local apex_class_added=false
    local apex_trigger_added=false
    local version_line="" # To store the <version> line for later insertion

    # Read the existing manifest line by line
    while IFS= read -r line; do
        # Extract the version line for re-insertion
        if [[ "$line" =~ \<version\>.*\</version\> ]]; then
            version_line="$line"
            continue # Skip adding it now, we'll add it at the end
        fi

        # Write lines to temp manifest
        echo "$line" >> "$temp_manifest"

        # Check if we've added the ApexClass/Trigger section
        if [[ "$line" =~ \<\/types\> && "$apex_class_added" == "false" ]]; then
            # Check if ApexClass is already defined in existing types
            if ! grep -q '<name>ApexClass</name>' "$MANIFEST_FILE"; then
                echo "        <types>" >> "$temp_manifest"
                echo "            <members>*</members>" >> "$temp_manifest"
                echo "            <name>ApexClass</name>" >> "$temp_manifest"
                echo "        </types>" >> "$temp_manifest"
                apex_class_added=true
            fi
        fi

        if [[ "$line" =~ \<\/types\> && "$apex_trigger_added" == "false" ]]; then
            # Check if ApexTrigger is already defined in existing types
            if ! grep -q '<name>ApexTrigger</name>' "$MANIFEST_FILE"; then
                echo "        <types>" >> "$temp_manifest"
                echo "            <members>*</members>" >> "$temp_manifest"
                echo "            <name>ApexTrigger</name>" >> "$temp_manifest"
                echo "        </types>" >> "$temp_manifest"
                apex_trigger_added=true
            fi
        fi

    done < "$MANIFEST_FILE"

    # Now, reconstruct the XML to ensure correct placement, especially for the version
    # This is a more robust way to add types if they don't exist, and place the version
    # A simple sed/awk might be brittle if XML structure varies.
    # We'll build the XML content and then insert the version.
    local temp_content=$(cat "$temp_manifest")
    local final_xml_content=""

    if [[ "$temp_content" =~ \<\/Package\> ]]; then
        # Insert types before </Package>
        final_xml_content=$(echo "$temp_content" | sed "s#</Package>#  <types>\n    <members>*</members>\n    <name>ApexClass</name>\n  </types>\n  <types>\n    <members>*</members>\n    <name>ApexTrigger</name>\n  </types>\n</Package>#g")
        # Remove any existing ApexClass/Trigger specific members from original manifest if they exist
        final_xml_content=$(echo "$final_xml_content" | sed -E '/<types>/{:a;/Apex(Class|Trigger)<\/name>/!{n;ba};/<members>[^<]*<\/members>/{/<\*\/members>/!d;};}')
    else
        # If no </Package> or other structural issue, fallback or log error
        log_error "Failed to find </Package> tag in manifest for modification."
        exit 1
    fi

    # Now, insert the version line right before the </Package> tag
    # This requires a more precise sed if the version line was stripped earlier.
    # Simpler approach: regenerate from scratch if complexity increases.
    # For now, let's just make sure ApexClass and ApexTrigger with * are there.

    # A more robust solution for modifying XML might use `xmlstarlet` or `xq` (based on yq/jq)
    # But for a simple shell script, using grep/sed for adding elements is common.

    # Let's simplify the insertion of * members for ApexClass and ApexTrigger.
    # We first remove any existing specific ApexClass/Trigger entries
    # Then we ensure the '*' entries are present.

    # Use sf project generate manifest to get the original version back
    sf project generate manifest --source-dir "$FORCE_APP_PATH" --output-dir "$MANIFEST_DIR" --name temp-apex-manifest > /dev/null
    local all_apex_xml=$(cat "$MANIFEST_DIR/temp-apex-manifest.xml")
    rm "$MANIFEST_DIR/temp-apex-manifest.xml" # Clean up temp manifest

    # Extract version from original manifest
    local original_version=$(grep '<version>' "$MANIFEST_FILE" | sed -E 's/.*<version>(.*)<\/version>.*/\1/')
    if [ -z "$original_version" ]; then
        original_version="58.0" # Default version if not found
    fi

    # Reconstruct the XML from the existing types in changed-components.xml
    # but forcing ApexClass and ApexTrigger to '*'
    local existing_types=""
    local current_type=""
    local in_type_block=false
    local has_apex_class_type=false
    local has_apex_trigger_type=false

    # Read original manifest to build existing types, excluding specific ApexClass/Trigger members
    while IFS= read -r line; do
        if [[ "$line" =~ \<types\> ]]; then
            in_type_block=true
            existing_types+="$line\n"
        elif [[ "$line" =~ \<\/types\> ]]; then
            in_type_block=false
            existing_types+="$line\n"
        elif [[ "$in_type_block" == "true" ]]; then
            if [[ "$line" =~ \<name\>ApexClass\</name\> ]]; then
                has_apex_class_type=true
                current_type="ApexClass"
            elif [[ "$line" =~ \<name\>ApexTrigger\</name\> ]]; then
                has_apex_trigger_type=true
                current_type="ApexTrigger"
            fi
            if [[ "$current_type" == "ApexClass" || "$current_type" == "ApexTrigger" ]]; then
                if ! [[ "$line" =~ \<members\>\*\</members\> ]]; then
                    # Skip specific members for ApexClass/Trigger
                    continue
                fi
            fi
            existing_types+="$line\n"
        fi
    done < "$MANIFEST_FILE"

    # Add the '*' members for ApexClass and ApexTrigger if not already present
    if [ "$has_apex_class_type" == "false" ]; then
        existing_types+="        <types>\n            <members>*</members>\n            <name>ApexClass</name>\n        </types>\n"
    elif ! grep -q '<members>*</members>' "$MANIFEST_FILE" | grep -q '<name>ApexClass</name>'; then
        # If ApexClass type block exists but doesn't have *, update it
        # This is more complex than simple grep/sed for a general case.
        # A quick fix might involve removing the type block and re-adding.
        existing_types=$(echo "$existing_types" | sed '/<types>/{ :a; /<\/types>/!{ N; s/\n/ /; ta }; s/<members>.*<\/members>/<members>*</members>/; }' | sed '/<name>ApexClass<\/name>/!b; p')
    fi

    if [ "$has_apex_trigger_type" == "false" ]; then
        existing_types+="        <types>\n            <members>*</members>\n            <name>ApexTrigger</name>\n        </types>\n"
    elif ! grep -q '<members>*</members>' "$MANIFEST_FILE" | grep -q '<name>ApexTrigger</name>'; then
        # Same as above for ApexTrigger
        existing_types=$(echo "$existing_types" | sed '/<types>/{ :a; /<\/types>/!{ N; s/\n/ /; ta }; s/<members>.*<\/members>/<members>*</members>/; }' | sed '/<name>ApexTrigger<\/name>/!b; p')
    fi


    # Final XML assembly
    echo "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>" > "$MANIFEST_FILE"
    echo "<Package xmlns=\"http://soap.sforce.com/2006/04/metadata\">" >> "$MANIFEST_FILE"
    echo -e "$existing_types" >> "$MANIFEST_FILE" # Add the collected types
    echo "    <version>$original_version</version>" >> "$MANIFEST_FILE" # Add version
    echo "</Package>" >> "$MANIFEST_FILE"

    log_success "Manifest updated to include all ApexClass and ApexTrigger members."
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


# Get list of changed files - use while loop to handle filenames with spaces
CHANGED_FILES_ARRAY=()
while IFS= read -r -d '' file; do
    if [[ -n "$file" && -f "$file" ]]; then
        CHANGED_FILES_ARRAY+=("$file")
    fi
done < <(git diff --name-only -z "$SOURCE_REF"..."$DEST_BRANCH" -- "$FORCE_APP_PATH")

if [ ${#CHANGED_FILES_ARRAY[@]} -gt 0 ]; then
    # Create temporary directory for changed files
    mkdir -p "$TEMP_DIR"
    
    # Copy only changed files to temp directory - properly handle filenames with spaces
    for file in "${CHANGED_FILES_ARRAY[@]}"; do
        # Create directory structure
        target_dir="$TEMP_DIR/$(dirname "$file")"
        mkdir -p "$target_dir"
        
        # Copy the file with proper quoting
        if [ -f "$file" ]; then
            cp "$file" "$TEMP_DIR/$file"
        else
            log_info "Skipping non-existent file: $file"
        fi
    done
    
    # Generate manifest from changed files
    log_info "Generating manifest for changed files"
    sf project generate manifest --source-dir "$TEMP_DIR" --output-dir "$MANIFEST_DIR" --name changed-components > /dev/null

    # Check if the generated manifest includes ApexClass or ApexTrigger
    if xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and (text()='ApexClass' or text()='ApexTrigger')]" "$MANIFEST_FILE" 2>/dev/null | grep -q .; then
        add_all_apex_to_manifest # Call the function to modify the manifest
    else
        log_info "No ApexClass or ApexTrigger found in changed files. Deploying only the delta."
    fi

    # Print tree and count for changed files
    print_tree "${CHANGED_FILES_ARRAY[@]}"
    file_count=${#CHANGED_FILES_ARRAY[@]}
    log_info "Total files in original delta: $file_count"
    log_success "Manifest for changed files (with ApexClass/Trigger if applicable) generated."
else
    log_success "No files changed in $FORCE_APP_PATH directory. Skipping deployment."
    cleanup # Ensure cleanup even if no changes
    exit $EXIT_NO_CHANGES
fi

# Final cleanup for the case where changes were found
cleanup