#!/bin/bash
set -e

NC="\033[0m"   # No Color / Reset
BOLD="\033[1m" # Bold
BLUE="\033[0;34m"
GREEN="\033[0;32m"
RED="\033[0;31m"

log_message() {
    local level="$1"
    local color="$2"
    local msg="$3"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - [$level] - $msg${NC}"
}

log_info() {
    log_message "INFO" "$BLUE" "$1"
}

echo "${BLUE}${BOLD}[$timestamp] - [INFO] - Checking if tests are needed...${NC}"
if xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and (text()='ApexClass' or text()='ApexTrigger')]" ./manifest/changed-components.xml 2>/dev/null | grep -q .; then
    log_info "Tests are needed"
    exit 0
else
    log_info "Tests are not needed"
    exit 1
fi
