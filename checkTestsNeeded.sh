#!/bin/bash
set -e

NC="\033[0m"   # No Color / Reset
BOLD="\033[1m" # Bold
BLUE="\033[0;34m"
GREEN="\033[0;32m"
RED="\033[0;31m"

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

log_info "🔍 Checking if tests are needed"
if xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and (text()='ApexClass' or text()='ApexTrigger')]" ./manifest/changed-components.xml 2>/dev/null | grep -q .; then
    log_success "Tests are needed"
    exit 0
else
    log_success "Tests are not needed"
    exit 1
fi
