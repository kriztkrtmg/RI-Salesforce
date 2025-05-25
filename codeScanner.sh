#!/bin/bash

# SF Scanner Results Parser
# Usage: ./parse-scanner-results.sh scanner-results.json

# Color codes
RED='\033[0;31m'        # High/Error
YELLOW='\033[1;33m'     # Medium/Warning  
BLUE='\033[0;34m'       # Low/Info
GREEN='\033[0;32m'      # Success
PURPLE='\033[0;35m'     # Security
CYAN='\033[0;36m'       # Performance
WHITE='\033[1;37m'      # Headers
GRAY='\033[0;90m'       # Borders
NC='\033[0m'            # No Color
BOLD='\033[1m'

# Run Salesforce scanner and output to JSON
SCAN_OUTPUT="scanner-results.json"

# Get changed files in the PR
git fetch origin $BITBUCKET_PR_DESTINATION_BRANCH
CHANGED_FILES=$(git diff --name-only origin/$BITBUCKET_PR_DESTINATION_BRANCH $BITBUCKET_BRANCH | grep -E '\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html)$')

if [ -z "$CHANGED_FILES" ]; then
    echo -e "${GREEN}No Apex or LWC files changed in this PR. Skipping scan.${NC}"
    exit 0
fi

echo -e "${BLUE}🔍 Running Salesforce Code Scanner on changed files:${NC}"
echo "$CHANGED_FILES"

sf plugins install @salesforce/sfdx-scanner
sf scanner run --target $CHANGED_FILES --format json --outfile "$SCAN_OUTPUT"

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
        *"Best Practices"*|*"bestpractices"*) echo "$GREEN" ;;
        *"Code Style"*|*"codestyle"*) echo "$YELLOW" ;;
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
echo -e "\n${BLUE}${BOLD}╔════════════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}${BOLD}║                                   SALESFORCE CODE ANALYZER RESULTS                                 ║${NC}"
echo -e "${BLUE}${BOLD}╠════════════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"

# Print summary first
echo -e "${BLUE}${BOLD}║ SUMMARY${NC}"
echo -e "${BLUE}${BOLD}╠════════════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"

# Extract and display summary
TOTAL_VIOLATIONS=$(jq -r '.summary.violationCount // 0' "$RESULTS_FILE")
FILES_WITH_VIOLATIONS=$(jq -r '.summary.fileCount // 0' "$RESULTS_FILE")

echo -e "${YELLOW}║ Total Violations: ${BOLD}$TOTAL_VIOLATIONS${NC}${YELLOW} | Files Affected: ${BOLD}$FILES_WITH_VIOLATIONS${NC}${YELLOW} ║${NC}"

# Count violations by severity
HIGH_COUNT=$(jq -r '[.results[].violations[] | select(.severity == "High" or .severity == "1")] | length' "$RESULTS_FILE" 2>/dev/null || echo "0")
MEDIUM_COUNT=$(jq -r '[.results[].violations[] | select(.severity == "Medium" or .severity == "2")] | length' "$RESULTS_FILE" 2>/dev/null || echo "0")
LOW_COUNT=$(jq -r '[.results[].violations[] | select(.severity == "Low" or .severity == "3")] | length' "$RESULTS_FILE" 2>/dev/null || echo "0")

echo -e "${WHITE}║ ${RED}●${NC} High: ${RED}$HIGH_COUNT${NC} ${WHITE}| ${YELLOW}●${NC} Medium: ${YELLOW}$MEDIUM_COUNT${NC} ${WHITE}| ${BLUE}●${NC} Low: ${BLUE}$LOW_COUNT${NC} ${WHITE}║${NC}"

echo -e "${WHITE}${BOLD}╠════════════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"

# Check if there are any violations
if [ "$TOTAL_VIOLATIONS" -eq 0 ]; then
    echo -e "${WHITE}║ ${GREEN}✅ No violations found! Code quality looks good.${NC} ${WHITE}║${NC}"
    echo -e "${WHITE}${BOLD}╚════════════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    exit 0
fi

# Print table header
echo -e "${YELLOW}║ DETAILED VIOLATIONS${NC}"
echo -e "${YELLOW}${BOLD}╠════════════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"
printf "${YELLOW}${BOLD}║ %-4s │ %-25s │ %-4s │ %-15s │ %-20s │ %-60s ║${NC}\n" "SEV" "FILE" "LINE" "CATEGORY" "RULE" "MESSAGE"
echo -e "${YELLOW}${BOLD}╠════════════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"

# Parse and display violations
jq -r '
.results[] as $result |
$result.fileName as $file |
$result.violations[]? |
{
    file: $file,
    line: (.line // "N/A"),
    column: (.column // "N/A"), 
    severity: (.severity // "Unknown"),
    category: (.category // "Unknown"),
    ruleName: (.ruleName // "Unknown"),
    message: (.message // "No message"),
    url: (.url // "")
}
' "$RESULTS_FILE" | jq -s 'sort_by(.severity == "High" | not) | sort_by(.severity == "Medium" | not) | .[]' | while IFS= read -r violation; do
    
    # Extract fields
    FILE=$(echo "$violation" | jq -r '.file' | sed 's|.*/||')  # Get just filename
    LINE=$(echo "$violation" | jq -r '.line')
    SEVERITY=$(echo "$violation" | jq -r '.severity')
    CATEGORY=$(echo "$violation" | jq -r '.category')
    RULE=$(echo "$violation" | jq -r '.ruleName')
    MESSAGE=$(echo "$violation" | jq -r '.message')
    
    # Get colors
    SEV_COLOR=$(get_severity_color "$SEVERITY")
    CAT_COLOR=$(get_category_color "$CATEGORY")
    
    # Truncate long fields
    FILE_TRUNC=$(truncate_text "$FILE" 25)
    CATEGORY_TRUNC=$(truncate_text "$CATEGORY" 15)
    RULE_TRUNC=$(truncate_text "$RULE" 20)
    MESSAGE_TRUNC=$(truncate_text "$MESSAGE" 60)
    
    # Format severity with color
    case "$SEVERITY" in
        "High"|"1") SEV_DISPLAY="${RED}HIGH${NC}" ;;
        "Medium"|"2") SEV_DISPLAY="${YELLOW}MED ${NC}" ;;
        "Low"|"3") SEV_DISPLAY="${BLUE}LOW ${NC}" ;;
        *) SEV_DISPLAY="${WHITE}UNK ${NC}" ;;
    esac
    
    # Print the row
    printf "${WHITE}║${NC} %-11s ${WHITE}│${NC} ${CAT_COLOR}%-25s${NC} ${WHITE}│${NC} %-4s ${WHITE}│${NC} %-15s ${WHITE}│${NC} %-20s ${WHITE}│${NC} %-60s ${WHITE}║${NC}\n" \
        "$SEV_DISPLAY" \
        "$FILE_TRUNC" \
        "$LINE" \
        "$CATEGORY_TRUNC" \
        "$RULE_TRUNC" \
        "$MESSAGE_TRUNC"
done

# Print footer
echo -e "${WHITE}${BOLD}╚════════════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"

# Print legend
echo -e "\n${WHITE}${BOLD}LEGEND:${NC}"
echo -e "${RED}● HIGH${NC}    - Critical issues that should be fixed immediately"
echo -e "${YELLOW}● MEDIUM${NC}  - Important issues that should be addressed"
echo -e "${BLUE}● LOW${NC}     - Minor issues or suggestions for improvement"
echo -e "\n${WHITE}${BOLD}CATEGORIES:${NC}"
echo -e "${PURPLE}● Security${NC}     - Security-related issues"
echo -e "${CYAN}● Performance${NC}  - Performance optimization opportunities"  
echo -e "${BLUE}● Design${NC}       - Code design and architecture"
echo -e "${GREEN}● Best Practices${NC} - Salesforce best practices"
echo -e "${YELLOW}● Code Style${NC}   - Code formatting and style"

echo ""