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

# Robust detection of changed files across PRs and same-branch merges
git fetch --all > /dev/null 2>&1 || true

CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
BASE_BRANCH="$BITBUCKET_PR_DESTINATION_BRANCH"

# Debug logging
echo "Debug: CURRENT_BRANCH=$CURRENT_BRANCH, BITBUCKET_PR_DESTINATION_BRANCH=$BITBUCKET_PR_DESTINATION_BRANCH" >&2

# Fallback order if PR destination is not available
if [ -z "$BASE_BRANCH" ]; then
    for candidate in develop dev main master qa uat; do
        if git ls-remote --heads origin "$candidate" > /dev/null 2>&1; then
            BASE_BRANCH="$candidate"
            break
        fi
    done
fi

# As a last resort, try the current branch's upstream
if [ -z "$BASE_BRANCH" ]; then
    BASE_BRANCH=$(git rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null | sed 's#^.*/##')
fi

echo "Debug: Selected BASE_BRANCH=$BASE_BRANCH" >&2

# Compute a stable base ref
BASE_REF=""
if [ -n "$BASE_BRANCH" ]; then
    # Try origin/branch first
    if git rev-parse --verify "origin/$BASE_BRANCH" > /dev/null 2>&1; then
        MERGE_BASE=$(git merge-base HEAD "origin/$BASE_BRANCH" 2>/dev/null)
        if [ -n "$MERGE_BASE" ]; then
            BASE_REF="$MERGE_BASE"
            echo "Debug: Using merge-base $MERGE_BASE from origin/$BASE_BRANCH" >&2
        fi
    fi

    # If origin/branch doesn't work, try just the branch name
    if [ -z "$BASE_REF" ] && git rev-parse --verify "$BASE_BRANCH" > /dev/null 2>&1; then
        MERGE_BASE=$(git merge-base HEAD "$BASE_BRANCH" 2>/dev/null)
        if [ -n "$MERGE_BASE" ]; then
            BASE_REF="$MERGE_BASE"
            echo "Debug: Using merge-base $MERGE_BASE from $BASE_BRANCH" >&2
        fi
    fi
fi

# If merge-base not available, fall back to upstream ref
if [ -z "$BASE_REF" ]; then
    UPSTREAM_REF=$(git rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null)
    if [ -n "$UPSTREAM_REF" ]; then
        BASE_REF="$UPSTREAM_REF"
        echo "Debug: Using upstream ref $UPSTREAM_REF" >&2
    fi
fi

echo "Debug: Final BASE_REF=$BASE_REF" >&2

# Compute changed files using the best available base
ALL_CHANGED_FILES=""
if [ -n "$BASE_REF" ] && [ "$BASE_REF" != "origin/" ] && [ "$BASE_REF" != "" ]; then
    echo "Debug: Attempting git diff $BASE_REF...HEAD" >&2
    ALL_CHANGED_FILES=$(git diff --name-only "$BASE_REF"...HEAD 2>/dev/null | tr '\n' ' ')
    if [ -n "$ALL_CHANGED_FILES" ]; then
        echo "Debug: Found changed files: $ALL_CHANGED_FILES" >&2
    else
        echo "Debug: No files changed since base." >&2
    fi
fi

# Fallback to last commit if still empty
if [ -z "$ALL_CHANGED_FILES" ]; then
    echo "Debug: Falling back to HEAD~1 HEAD diff" >&2
    ALL_CHANGED_FILES=$(git diff --name-only HEAD~1 HEAD 2>/dev/null | tr '\n' ' ')
    if [ -n "$ALL_CHANGED_FILES" ]; then
        echo "Debug: Found changed files (HEAD~1..HEAD): $ALL_CHANGED_FILES" >&2
    else
        echo "Debug: No files changed in HEAD~1..HEAD." >&2
    fi
fi

# Filter files into different categories
SCAN_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html|email|auradoc|design|json)$' | tr '\n' ' ')
DEPLOY_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html|email|auradoc|design|asset|json|png|md)$' | tr '\n' ' ')
TEST_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\.(cls|trigger|apex)$' | tr '\n' ' ')

# Write files to manifest directory
echo "$SCAN_FILES" > manifest/changed-files-scan.txt
echo "$DEPLOY_FILES" > manifest/changed-files-deploy.txt
echo "$TEST_FILES" > manifest/changed-files-test.txt

# Set permissions
chmod 644 manifest/changed-files-scan.txt
chmod 644 manifest/changed-files-deploy.txt
chmod 644 manifest/changed-files-test.txt

# Create flag files if no files in respective categories
if [ -z "$SCAN_FILES" ]; then
    echo "NO_SCAN_NEEDED" > manifest/no-scan-flag.txt
    chmod 644 manifest/no-scan-flag.txt
    log_info "No files need scanning. Created no-scan-flag.txt"
else
    SCAN_FILES_LINES=$(echo "$SCAN_FILES" | tr ' ' '\n' | sed '/^$/d')
    SCAN_FILES_COLORED=$(printf "%s\n" "$SCAN_FILES_LINES" | while IFS= read -r line; do printf "%b%s%b\n" "$BLUE" "$line" "$NC"; done)
    log_info "Files to scan:\n${SCAN_FILES_COLORED}"
fi

if [ -z "$DEPLOY_FILES" ]; then
    echo "NO_DEPLOYMENT_NEEDED" > manifest/no-deployment-flag.txt
    chmod 644 manifest/no-deployment-flag.txt
    log_info "No files need deployment. Created no-deployment-flag.txt"
else
    DEPLOY_FILES_LINES=$(echo "$DEPLOY_FILES" | tr ' ' '\n' | sed '/^$/d')
    DEPLOY_FILES_COLORED=$(printf "%s\n" "$DEPLOY_FILES_LINES" | while IFS= read -r line; do printf "%b%s%b\n" "$BLUE" "$line" "$NC"; done)
    log_info "Files to deploy:\n${DEPLOY_FILES_COLORED}"
fi

if [ -n "$TEST_FILES" ]; then
    TEST_FILES_LINES=$(echo "$TEST_FILES" | tr ' ' '\n' | sed '/^$/d')
    TEST_FILES_COLORED=$(printf "%s\n" "$TEST_FILES_LINES" | while IFS= read -r line; do printf "%b%s%b\n" "$BLUE" "$line" "$NC"; done)
    log_info "Files requiring tests:\n${TEST_FILES_COLORED}"
else
    log_info "No files require tests"
fi

log_success "Diff generation completed successfully"
