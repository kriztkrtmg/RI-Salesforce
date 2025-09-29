#!/bin/bash

# =============================================================================
# codeScanner.sh
# =============================================================================
# This script runs the Salesforce Code Scanner on specified files and formats
# the output in a readable, color-coded format. It can scan either all files
# or just the files changed in a pull request.
#
# Usage:
#   ./codeScanner.sh [file_list]
#
# Parameters:
#   file_list        - Optional. Space-separated list of files to scan.
#                      If not provided, scans files changed in the PR.
#
# Examples:
#   # Scan all files changed in the PR
#   ./codeScanner.sh
#
#   # Scan specific files
#   ./codeScanner.sh "force-app/main/classes/*.cls force-app/main/lwc/*.js"
#
# Output:
#   - Generates scanner-results.json with raw scan results
#   - Displays formatted output with:
#     * Summary of violations by severity
#     * Detailed list of violations grouped by file and rule
#     * Color-coded severity levels and categories
#     * Full violation messages
#
# Notes:
#   - Requires sf CLI with scanner plugin installed
#   - Uses jq for JSON processing
#   - Color-coded output for better readability
# =============================================================================

# SF Scanner Results Parser
# Usage: ./parse-scanner-results.sh scanner-results.json

# Color codes
RED='\033[0;31m'        # High/Error
YELLOW='\033[0;33m'     # Medium/Warning
BLUE='\033[0;34m'       # Low/Info
GREEN='\033[0;32m'      # Success
PURPLE='\033[0;35m'     # Security
CYAN='\033[0;36m'       # Performance
WHITE='\033[0;37m'      # Headers
GRAY='\033[0;90m'       # Borders
NC='\033[0m'            # No Color
BOLD='\033[1m'

# Function for logging
log_message() {
    local color="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - $msg${NC}"

}
log_error() {
    log_message "$RED" "❌ $1"
}
log_warning() {
    log_message "$YELLOW" "⚠️ $1"
}

# Run Salesforce scanner and output to JSON
SCAN_OUTPUT="scanner-results.json"

RUN_SCAN=${RUN_CODE_SCANNER:-true}
if [ "$RUN_SCAN" = "false" ]; then
    echo -e "${GREEN}Skipping scan as RUN_CODE_SCANNER is false.${NC}"
    exit 0
fi

# If a path or file list is provided as the first argument, use it for CHANGED_FILES
if [ -n "$1" ]; then
    CHANGED_FILES="$1"
else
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
    if [ -n "$BASE_REF" ] && [ "$BASE_REF" != "origin/" ] && [ "$BASE_REF" != "" ]; then
        echo "Debug: Attempting git diff $BASE_REF...HEAD" >&2
        ALL_CHANGED_FILES=$(git diff --name-only "$BASE_REF"...HEAD 2>/dev/null | tr '\n' ' ')
        CHANGED_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html)$')
        if [ -n "$CHANGED_FILES" ]; then
            echo "Files to scan: $CHANGED_FILES" >&2
        else
            if [ -n "$ALL_CHANGED_FILES" ]; then
                echo "Changed files are non-Salesforce (skipping scan): $ALL_CHANGED_FILES" >&2
            else
                echo "No files changed since base." >&2
            fi
        fi
    fi

    # Fallback to last commit if still empty
    if [ -z "$CHANGED_FILES" ]; then
        echo "Debug: Falling back to HEAD~1 HEAD diff" >&2
        ALL_CHANGED_FILES=$(git diff --name-only HEAD~1 HEAD 2>/dev/null | tr '\n' ' ')
        CHANGED_FILES=$(echo "$ALL_CHANGED_FILES" | tr ' ' '\n' | grep -E '\\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html)$')
        if [ -n "$CHANGED_FILES" ]; then
            echo "Files to scan (HEAD~1..HEAD): $CHANGED_FILES" >&2
        else
            if [ -n "$ALL_CHANGED_FILES" ]; then
                echo "Changed files are non-Salesforce in HEAD~1..HEAD (skipping scan): $ALL_CHANGED_FILES" >&2
            else
                echo "No files changed in HEAD~1..HEAD." >&2
            fi
        fi
    fi
fi

if [ -z "$CHANGED_FILES" ]; then
    echo -e "${GREEN}No Apex or LWC files changed in this PR. Skipping scan.${NC}"
    # Create flag file to indicate no deployment needed
    mkdir -p manifest
    echo "NO_DEPLOYMENT_NEEDED" > "manifest/no-deployment-flag.txt"
    chmod 644 "manifest/no-deployment-flag.txt"
    echo "Debug: Created flag file with permissions:"
    ls -la "manifest/no-deployment-flag.txt"
    exit 0
fi

echo -e "${BLUE}🔍 Running Salesforce Code Scanner on changed files:${NC}"
echo "$CHANGED_FILES"

# Check if the sfdx-scanner plugin is installed
if ! sf plugins inspect @salesforce/sfdx-scanner > /dev/null 2>&1; then
  sf plugins install @salesforce/sfdx-scanner > /dev/null 2>&1
fi

sf scanner run --target $CHANGED_FILES \
--engine=pmd \
--engine=pmd-appexchange \
--engine=retire-js \
--engine=cpd \
--engine=eslint-lwc \
--format json --outfile "$SCAN_OUTPUT" > /dev/null 2>&1

# Check if scan succeeded and file exists
if [ ! -f "$SCAN_OUTPUT" ]; then
    echo -e "${RED}Error: Scanner results file not found: $SCAN_OUTPUT${NC}"
    exit 1
fi

RESULTS_FILE="$SCAN_OUTPUT"

# Function to get color based on severity
get_severity_color() {
    case "$1" in
        "High"|"1") echo "$RED" ;;
        "Medium"|"2") echo "$YELLOW" ;;
        "Low"|"3") echo "$BLUE" ;;
        *) echo "$WHITE" ;;
    esac
}

# Function to get color based on category
get_category_color() {
    case "$1" in
        *"Security"*|*"security"*) echo "$PURPLE" ;;
        *"Performance"*|*"performance"*) echo "$CYAN" ;;
        *"Design"*|*"design"*) echo "$BLUE" ;;
        *"Best Practices"*|*"bestpractices"*|*"suggestion"*) echo "$GREEN" ;;
        *"Code Style"*|*"codestyle"*) echo "$YELLOW" ;;
        *"Problem"*|*"problem"*) echo "$RED" ;;
        *"Documentation"*|*"documentation"*) echo "$GRAY" ;;
        *) echo "$WHITE" ;;
    esac
}

# Function to truncate text
truncate_text() {
    local text="$1"
    local max_length="$2"
    if [ ${#text} -gt $max_length ]; then
        echo "${text:0:$((max_length-3))}..."
    else
        echo "$text"
    fi
}

# Print header
echo -e "${BLUE}${BOLD}╔═════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}${BOLD}║                                                      SALESFORCE CODE ANALYZER RESULTS                                                           ║${NC}"
echo -e "${BLUE}${BOLD}╚═════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"

# Detect if the root is an array or object
IS_ARRAY=$(jq 'if type=="array" then 1 else 0 end' "$RESULTS_FILE")

if [ "$IS_ARRAY" -eq 1 ]; then
    # Array format: count violations and files
    TOTAL_VIOLATIONS=$(jq '[.[].violations | length] | add // 0' "$RESULTS_FILE")
    FILES_WITH_VIOLATIONS=$(jq 'map(select(.violations | length > 0)) | length' "$RESULTS_FILE")
else
    # Object format (original logic)
    TOTAL_VIOLATIONS=$(jq -r '.summary.violationCount // 0' "$RESULTS_FILE")
    FILES_WITH_VIOLATIONS=$(jq -r '.summary.fileCount // 0' "$RESULTS_FILE")
fi

if [ "$TOTAL_VIOLATIONS" -ne 0 ]; then

    printf "${BLUE} ${YELLOW}Total Violations: ${BOLD}$TOTAL_VIOLATIONS${NC}${YELLOW} | Files Affected: ${BOLD}$FILES_WITH_VIOLATIONS${NC}${BLUE}${BOLD}${NC}\n"
    # Count violations by severity
    HIGH_COUNT=$(jq '[.[].violations[] | select(.severity == 1)] | length' "$RESULTS_FILE")
    MEDIUM_COUNT=$(jq '[.[].violations[] | select(.severity == 2)] | length' "$RESULTS_FILE")
    LOW_COUNT=$(jq '[.[].violations[] | select(.severity == 3)] | length' "$RESULTS_FILE")
    OTHER_COUNT=$(jq '[.[].violations[] | select(.severity != 1 and .severity != 2 and .severity != 3)] | length' "$RESULTS_FILE")

    printf " ${RED}●${NC} High: ${RED}$HIGH_COUNT${NC} ${WHITE}| ${YELLOW}●${NC} Medium: ${YELLOW}$MEDIUM_COUNT${NC} ${WHITE}| ${BLUE}●${NC} Low: ${BLUE}$LOW_COUNT${NC} ${WHITE}| ${WHITE}●${NC} Other: ${WHITE}$OTHER_COUNT${NC}\n"

    # Count violations by category
    SECURITY_COUNT=$(jq '[.[].violations[] | select(.category | contains("Security"))] | length' "$RESULTS_FILE")
    PERFORMANCE_COUNT=$(jq '[.[].violations[] | select(.category | contains("Performance"))] | length' "$RESULTS_FILE")
    DESIGN_COUNT=$(jq '[.[].violations[] | select(.category | contains("Design"))] | length' "$RESULTS_FILE")
    BEST_PRACTICES_COUNT=$(jq '[.[].violations[] | select(.category | contains("Best Practices") or contains("suggestion"))] | length' "$RESULTS_FILE")
    CODE_STYLE_COUNT=$(jq '[.[].violations[] | select(.category | contains("Code Style"))] | length' "$RESULTS_FILE")
    PROBLEM_COUNT=$(jq '[.[].violations[] | select(.category | contains("problem"))] | length' "$RESULTS_FILE")
    DOCUMENTATION_COUNT=$(jq '[.[].violations[] | select(.category | contains("Documentation"))] | length' "$RESULTS_FILE")

    printf " ${PURPLE}●${NC} Security: ${PURPLE}$SECURITY_COUNT${NC} ${WHITE}| ${CYAN}●${NC} Performance: ${CYAN}$PERFORMANCE_COUNT${NC} ${WHITE}| ${BLUE}●${NC} Design: ${BLUE}$DESIGN_COUNT${NC} ${WHITE}| ${GREEN}●${NC} Best Practices: ${GREEN}$BEST_PRACTICES_COUNT${NC} "
    printf " ${YELLOW}●${NC} Code Style: ${YELLOW}$CODE_STYLE_COUNT${NC} ${WHITE}| ${RED}●${NC} Problem: ${RED}$PROBLEM_COUNT${NC} ${WHITE}| ${GRAY}●${NC} Documentation: ${GRAY}$DOCUMENTATION_COUNT${NC}\n"
fi
# Check if there are any violations
if [ "$TOTAL_VIOLATIONS" -eq 0 ]; then
    echo -e "${BLUE}${BOLD}╔═════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
    printf  "${BLUE}${BOLD}║ ${GREEN}✅ No violations found! Code quality looks good.${NC} %-95s${BLUE}${BOLD}║${NC}\n"
    echo -e "${BLUE}${BOLD}╚═════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"

    exit 0
fi


echo -e "${BLUE}${BOLD}╔═════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
printf  "${BLUE}${BOLD}║ VIOLATION DETAILS %-125s ║${NC}\n"
printf  "${BLUE}${BOLD}║${WHITE}%-1sSEV%-2s │ ${YELLOW}FILE%-36s${NC} │ CATEGORY%-7s │ RULE%-26s │ ${GREEN}LINE(s)%-6s${BLUE} %-28s${BOLD}║${NC}\n"
printf  "${BLUE}${BOLD}║${WHITE}         %sMESSAGE${BLUE}${BOLD} %-128s║${NC}\n"
echo -e "${BLUE}${BOLD}╚═════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"

# Print table header
# printf "${BLUE}${BOLD}║ %-6s │ %-40s │ %-5s │ %-15s │ %-20s │ %-42s ║${NC}\n" "SEV" "FILE" "LINE" "CATEGORY" "RULE" "MESSAGE"
# echo -e "${BLUE}${BOLD}╚═════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"

jq -c '
  [ .[] | .fileName as $file | .violations[] | {
      file: ($file | gsub(".*/";"")),
      line, severity, category, ruleName, message
    } ]
  | group_by([.file, .category, .ruleName, .message, .severity])
  | map({
      file: .[0].file,
      severity: .[0].severity,
      category: .[0].category,
      ruleName: .[0].ruleName,
      message: .[0].message,
      lines: map(.line) | sort | join(", "),
      line_count: (map(.line) | length)
    })
  | sort_by(.severity, .category, .file, -(.line_count))
  | .[]
' "$RESULTS_FILE" | while IFS= read -r violation; do
    FILE=$(echo "$violation" | jq -r '.file')
    LINES=$(echo "$violation" | jq -r '.lines')
    SEVERITY=$(echo "$violation" | jq -r '.severity')
    CATEGORY=$(echo "$violation" | jq -r '.category')
    RULE=$(echo "$violation" | jq -r '.ruleName')
    MESSAGE=$(echo "$violation" | jq -r '.message' | tr '\n' ' ' | sed 's/  */ /g')

    # Set color and label for severity
    case "$SEVERITY" in
        1) SEV_DISPLAY="${RED}HIGH${NC}  " ;;
        2) SEV_DISPLAY="${YELLOW}MEDIUM${NC}" ;;
        3) SEV_DISPLAY="${BLUE}LOW${NC}   " ;;
        4|5) SEV_DISPLAY="${WHITE}OTHER${NC} " ;;
        *) SEV_DISPLAY="${WHITE}UNK${NC}   " ;;
    esac

    CATEGORY_COLOR=$(get_category_color "$CATEGORY")

    # Print the first line: severity, file (bold), category (color), rule, lines (green)
    printf "${WHITE} %-6b │ ${YELLOW}%-40s${NC} │ %b%-15s${NC} │ %-30s │ ${GREEN}%-10s${NC}\n" \
        "$SEV_DISPLAY" \
        "$FILE" \
        "$CATEGORY_COLOR" "$CATEGORY" \
        "$RULE" \
        "$LINES"

    # Print the second line: indented message (full, no truncation)
    printf "          %s\n" "$MESSAGE"
done

# Print footer
echo -e "${BLUE}${BOLD}══════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════════${NC}"

# Print legend
echo -e "${WHITE}${BOLD}LEGEND:${NC}"
echo -e "${RED}● HIGH${NC}           | Critical issues that should be fixed immediately"
echo -e "${YELLOW}● MEDIUM${NC}         | Important issues that should be addressed"
echo -e "${BLUE}● LOW${NC}            | Minor issues or suggestions for improvement"
echo -e "${WHITE}● OTHER${NC}          | Best practices and other issues"

# echo -e "\n${WHITE}${BOLD}CATEGORIES:${NC}"
# echo -e "${PURPLE}● Security${NC}       | Security-related issues"
# echo -e "${CYAN}● Performance${NC}    | Performance optimization opportunities"
# echo -e "${BLUE}● Design${NC}         | Code design and architecture"
# echo -e "${GREEN}● Best Practices${NC} | Salesforce best practices"
# echo -e "${YELLOW}● Code Style${NC}     | Code formatting and style"
# echo -e "${RED}● Problem${NC}        | Avoidable issues that need attention"
# echo -e "${GRAY}● Documentation${NC}  | Documentation-related issues"


# Check for missing ApexDoc comment violations
if grep -q 'Missing ApexDoc comment' "$SCAN_OUTPUT"; then
    printf '\n'
    log_error "ApexDoc violation: One or more classes or methods are missing ApexDoc comments."
    exit 1
fi

# Show warning if any cyclomatic complexity violation exists
if grep -q 'CyclomaticComplexity' "$SCAN_OUTPUT" ; then
    printf '\n'
    log_warning "Cyclomatic complexity warning: One or more classes or methods exceed the recommended complexity."
fi

# Show warning if any NCSS line count violation exists
if grep -q 'NcssMethodCount' "$SCAN_OUTPUT" ; then
    printf '\n'
    log_warning "NCSS warning: One or more methods hit or exceed the NCSS line count limit."
fi

# Show warning for cognitive complexity
if grep -q 'CognitiveComplexity' "$SCAN_OUTPUT" ; then
    printf '\n'
    log_warning "Cognitive complexity warning: One or more methods exceed the recommended cognitive complexity."
fi
