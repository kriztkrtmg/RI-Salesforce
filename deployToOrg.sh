#!/bin/bash
set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function for logging
log_message() {
    local color="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo -e "${color}${BOLD}[$timestamp] - $msg${NC}"
}

log() {
    log_message "$BLUE" "📝 $1"
}

success() {
    log_message "$GREEN" "✅ $1"
}

warning() {
    log_message "$YELLOW" "⚠️  $1"
}

error() {
    log_message "$RED" "❌ $1"
}

# Check required parameters
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ]; then
    error "Usage: $0 <org_alias> <run_tests> <deploy_all_files>"
    exit 1
fi

ORG_ALIAS=$1
RUN_TESTS=$2
DEPLOY_ALL_FILES=$3

log "Starting deployment to $ORG_ALIAS org..."

# Set test flag if needed
TEST_FLAG=""
if [ "$RUN_TESTS" = "true" ]; then
    log "Tests will be run during deployment"
    TEST_FLAG="-l RunLocalTests"
fi

# Deploy based on flags
if [ "$DEPLOY_ALL_FILES" = "true" ]; then
    log "Deploying all files to $ORG_ALIAS..."
    sf project deploy start --target-org $ORG_ALIAS -d "force-app/main" --ignore-conflicts $TEST_FLAG -w 60 --concise
    success "Full deployment completed successfully!"
elif [ -f "./manifest/changed-components.xml" ]; then
    log "Deploying changed components to $ORG_ALIAS..."
    sf project deploy start --target-org $ORG_ALIAS --manifest ./manifest/changed-components.xml --ignore-conflicts $TEST_FLAG -w 60 --concise
    success "Partial deployment completed successfully!"
else
    warning "For partial deployment, a manifest file is expected but not found. Exiting..."
    exit 0
fi 