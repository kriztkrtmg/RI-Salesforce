#!/bin/bash

# =============================================================================
# diffGenerator.sh
# =============================================================================
# This script generates three separate file lists based on changed files:
# 1. changed-files-scan.txt    - Files that need code quality scanning
# 2. changed-files-deploy.txt  - All Salesforce files that need deployment
# 3. changed-files-test.txt    - Files that require tests when changed
#
# Usage:
#   ./diffGenerator.sh
#
# Output:
#   - manifest/changed-files-scan.txt
#   - manifest/changed-files-deploy.txt
#   - manifest/changed-files-test.txt
#   - manifest/no-scan-flag.txt (if no scan files)
#   - manifest/no-deployment-flag.txt (if no deploy files)
#
# Notes:
#   - Uses robust base detection logic to handle edge cases
#   - Handles same-branch merges, missing origin refs, etc.
#   - Creates appropriate flag files for downstream steps
# =============================================================================

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m'
BOLD='\033[1m'

# Function for logging
log_message() {
    local color="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - $msg${NC}"
}

log_info() {
    log_message "$BLUE" "ⓘ $1"
}

log_success() {
    log_message "$GREEN" "✅ $1"
}

log_error() {
    log_message "$RED" "❌ $1"
    exit 1
}

# Create manifest directory
mkdir -p manifest

# Ensure full git history is available (GitHub Actions containers may shallow clone despite fetch-depth: 0)
if git rev-parse --is-shallow-repository 2>/dev/null | grep -q true; then
    log_info "Shallow clone detected. Fetching full history..."
    git fetch --unshallow origin 2>/dev/null || git fetch origin --depth=500 2>/dev/null || log_info "Warning: Could not deepen clone"
fi

# CI-agnostic env vars (support both GitHub Actions and Bitbucket Pipelines)
CI_PR_BASE="${CI_PR_BASE_BRANCH:-${BITBUCKET_PR_DESTINATION_BRANCH:-}}"
CI_CURRENT="${CI_BRANCH:-${BITBUCKET_BRANCH:-}}"

# Determine base reference
if [ -n "$CI_PR_BASE" ]; then
    # Pull Request: Compare against destination branch
    BASE_BRANCH="$CI_PR_BASE"
    log_info "Detected Pull Request - comparing against: $BASE_BRANCH"
else
    # Branch deployment: Compare against remote version of current branch
    BASE_BRANCH="${CI_CURRENT:-$(git rev-parse --abbrev-ref HEAD 2>/dev/null)}"
    log_info "Detected branch deployment - comparing against: origin/$BASE_BRANCH"
fi

# Check if this is a branch deployment that should deploy everything (release/qa-*, master)
IS_BRANCH_DEPLOYMENT=false
# Debug: Log branch information
log_info "Debug: CI_PR_BASE_BRANCH=${CI_PR_BASE:-empty}"
log_info "Debug: BASE_BRANCH=$BASE_BRANCH"
log_info "Debug: CI_BRANCH=${CI_CURRENT:-empty}"

# Check if branch matches QA deployment branches that need full deployment
# Note: master is excluded — UAT/Prod deploy only changed metadata via custom pipelines
if [ -z "$CI_PR_BASE" ] && [[ "$BASE_BRANCH" =~ ^(release/qa-[^/]+/.*)$ ]]; then
    IS_BRANCH_DEPLOYMENT=true
    log_info "Detected branch deployment ($BASE_BRANCH) - will deploy all files"
    echo "DEPLOY_ALL_FILES" > manifest/deploy-all-flag.txt
    chmod 644 manifest/deploy-all-flag.txt
    log_success "Created deploy-all-flag.txt for branch deployment"
    # Verify file was created
    if [ -f "manifest/deploy-all-flag.txt" ]; then
        log_info "Verified: deploy-all-flag.txt exists"
    else
        log_error "ERROR: deploy-all-flag.txt was not created!"
    fi
    # Remove no-deployment-flag if it exists (from previous runs or edge cases)
    if [ -f "manifest/no-deployment-flag.txt" ]; then
        rm -f manifest/no-deployment-flag.txt
        log_info "Removed no-deployment-flag.txt (branch deployment requires full deployment)"
    fi
else
    log_info "Not a branch deployment: CI_PR_BASE_BRANCH=${CI_PR_BASE:-empty}, BASE_BRANCH=$BASE_BRANCH"
fi

# Determine base reference for diff comparison
if [ -z "$CI_PR_BASE" ] && [ "$BASE_BRANCH" = "$CI_CURRENT" ]; then
    # Push to same branch (e.g., push to master): compare against previous commit
    log_info "Push to $BASE_BRANCH detected."

    # Strategy 1: Use HEAD~1
    MERGE_BASE=$(git rev-parse HEAD~1 2>/dev/null)
    if [ -n "$MERGE_BASE" ]; then
        BASE_REF="HEAD~1"
        log_info "Using HEAD~1 as base reference: $MERGE_BASE"
    # Strategy 2: Use the before-SHA from the push event (passed from workflow)
    elif [ -n "${CI_BEFORE_SHA:-}" ] && [ "$CI_BEFORE_SHA" != "0000000000000000000000000000000000000000" ]; then
        MERGE_BASE="$CI_BEFORE_SHA"
        BASE_REF="$CI_BEFORE_SHA"
        log_info "Using CI_BEFORE_SHA as base reference: $MERGE_BASE"
    # Strategy 3: Try fetching origin and use origin/$BASE_BRANCH
    else
        log_info "HEAD~1 unavailable. Attempting to fetch origin/$BASE_BRANCH..."
        git fetch origin "$BASE_BRANCH" --depth=100 2>/dev/null || true
        if git rev-parse --verify "origin/$BASE_BRANCH" > /dev/null 2>&1; then
            MERGE_BASE=$(git merge-base HEAD "origin/$BASE_BRANCH" 2>/dev/null)
            BASE_REF="origin/$BASE_BRANCH"
            log_info "Using origin/$BASE_BRANCH as base reference"
        else
            log_error "Cannot determine base reference for push to $BASE_BRANCH. Ensure fetch-depth: 0 in checkout or set CI_BEFORE_SHA."
        fi
    fi
else
    # Fetch the base reference (skip if already available from checkout)
    if git rev-parse --verify "origin/$BASE_BRANCH" > /dev/null 2>&1; then
        log_info "Base ref origin/$BASE_BRANCH already available (from checkout)"
    else
        log_info "Fetching git refs..."
        git fetch origin "$BASE_BRANCH" --depth=100 > /dev/null 2>&1 || \
        git fetch origin "+refs/heads/$BASE_BRANCH:refs/remotes/origin/$BASE_BRANCH" --depth=100 > /dev/null 2>&1 || \
        log_error "Failed to fetch base branch: $BASE_BRANCH"
    fi

    BASE_REF="origin/$BASE_BRANCH"

    # Verify base ref exists
    if ! git rev-parse --verify "$BASE_REF" > /dev/null 2>&1; then
        log_error "Cannot find base reference: $BASE_REF"
    fi

    # Find merge base
    MERGE_BASE=$(git merge-base HEAD "$BASE_REF" 2>/dev/null)

    if [ -z "$MERGE_BASE" ]; then
        log_error "Cannot find merge base between HEAD and $BASE_REF. Branches may be unrelated or fetch depth insufficient."
    fi
fi

log_info "Found merge base: $MERGE_BASE"

# Get changed files since merge base
# For branch deployments, we still calculate changes for scanning/testing, but deployment uses all files
ALL_CHANGED_FILES=$(git diff --name-only "$MERGE_BASE"...HEAD 2>/dev/null | tr '\n' ' ')

# Fallback: if diff is empty on master (e.g. custom pipeline where HEAD == origin/master),
# compare against the parent commit to capture the latest merge changes
if [ -z "$ALL_CHANGED_FILES" ] && [ "$BASE_BRANCH" = "master" ]; then
    log_info "No diff against origin/master. Falling back to HEAD~1 to detect latest merge changes..."
    ALL_CHANGED_FILES=$(git diff --name-only HEAD~1 HEAD 2>/dev/null | tr '\n' ' ')
fi

if [ -z "$ALL_CHANGED_FILES" ]; then
    log_info "No files changed compared to base reference"
else
    FILE_COUNT=$(echo "$ALL_CHANGED_FILES" | wc -w | tr -d ' ')
    log_success "Found $FILE_COUNT changed file(s) compared to base reference"

    # Display changed files (limit to first 20 for readability)
    log_info "Changed files:"
    echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | while read -r file; do
        [ -n "$file" ] && echo "  - $file"
    done
fi

# Filter files into different categories
SCAN_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html|email|auradoc|design|json)$' | tr '\n' ' ')
DEPLOY_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html|email|auradoc|design|asset|json|png|md)$' | tr '\n' ' ')
TEST_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\.(cls|trigger|apex)$' | tr '\n' ' ')

# Add companion metadata files for Salesforce components
add_companion_files() {
    local files="$1"
    local result="$files"

    # For each file, check if it has a companion metadata file
    for file in $files; do
        if [[ "$file" =~ \.(email|cmp|page|component|dashboard|report|layout|tab|theme|lwc)$ ]]; then
            # Get just the filename without extension
            local file_name="$(basename "$file")"
            local base_name="${file_name%.*}"
            local extension="${file_name##*.}"
            local dir_name="$(dirname "$file")"

            # Check for common metadata patterns
            for pattern in ".${extension}-meta.xml" ".xml" "-meta.json"; do
                local meta_file="${dir_name}/${base_name}${pattern}"
                if [ -f "$meta_file" ]; then
                    # Add to result if not already present
                    if ! echo "$result" | grep -q "$meta_file"; then
                        result="$result $meta_file"
                        log_info "Added companion file: $meta_file" >&2
                    fi
                fi
            done
        fi
    done

    echo "$result"
}

# Enhance deploy files with companion metadata
DEPLOY_FILES=$(add_companion_files "$DEPLOY_FILES")

# Write files to manifest directory
echo "$SCAN_FILES" > manifest/changed-files-scan.txt
echo "$DEPLOY_FILES" > manifest/changed-files-deploy.txt
echo "$TEST_FILES" > manifest/changed-files-test.txt

# Set permissions
chmod 644 manifest/changed-files-scan.txt
chmod 644 manifest/changed-files-deploy.txt
chmod 644 manifest/changed-files-test.txt

# Create flag files and log results
if [ -z "$SCAN_FILES" ]; then
    echo "NO_SCAN_NEEDED" > manifest/no-scan-flag.txt
    chmod 644 manifest/no-scan-flag.txt
    log_info "No files need scanning. Created no-scan-flag.txt"
else
    SCAN_COUNT=$(echo "$SCAN_FILES" | wc -w | tr -d ' ')
    log_info "Files to scan: $SCAN_COUNT"
fi

if [ -z "$DEPLOY_FILES" ]; then
    # For branch deployments, we deploy all files, so don't create no-deployment-flag
    if [ "$IS_BRANCH_DEPLOYMENT" = "false" ]; then
        echo "NO_DEPLOYMENT_NEEDED" > manifest/no-deployment-flag.txt
        chmod 644 manifest/no-deployment-flag.txt
        log_info "No files need deployment. Created no-deployment-flag.txt"
    else
        log_info "Branch deployment detected - will deploy all files (ignoring empty changed files list)"
    fi
else
    DEPLOY_COUNT=$(echo "$DEPLOY_FILES" | wc -w | tr -d ' ')
    log_info "Files to deploy: $DEPLOY_COUNT"
    # For branch deployments, note that all files will be deployed regardless
    if [ "$IS_BRANCH_DEPLOYMENT" = "true" ]; then
        log_info "Note: Branch deployment will deploy all files, not just the $DEPLOY_COUNT changed files"
    fi
fi

if [ -n "$TEST_FILES" ]; then
    TEST_COUNT=$(echo "$TEST_FILES" | wc -w | tr -d ' ')
    log_info "Files requiring tests: $TEST_COUNT"
else
    # For branch deployments, we deploy all files (which may include apex), so don't create no-test-flag
    # Tests should run to validate the full deployment
    if [ "$IS_BRANCH_DEPLOYMENT" = "false" ]; then
        echo "NO_TESTS_NEEDED" > manifest/no-test-flag.txt
        chmod 644 manifest/no-test-flag.txt
        log_info "No files require tests. Created no-test-flag.txt"
    else
        log_info "Branch deployment detected - tests will run to validate full deployment (ignoring empty test files list)"
    fi
fi

log_success "Diff generation completed successfully"