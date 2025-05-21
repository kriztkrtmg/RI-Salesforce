#!/bin/bash
set -e

NC="\033[0m"   # No Color / Reset
BOLD="\033[1m" # Bold
BLUE="\033[0;34m"
GREEN="\033[0;32m"
RED="\033[0;31m"

timestamp=$(date "+%Y-%m-%d %H:%M:%S")

echo "${BLUE}${BOLD}[$timestamp] - [INFO] - Checking if tests are needed...${NC}"
if xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and (text()='ApexClass' or text()='ApexTrigger')]" ./manifest/changed-components.xml 2>/dev/null | grep -q .; then
    echo "${GREEN}${BOLD}[$timestamp] - [INFO] - Tests are needed.${NC}"
    exit 0
else
    echo "${RED}${BOLD}[$timestamp] - [INFO] - Tests are not needed.${NC}"
    exit 1
fi
