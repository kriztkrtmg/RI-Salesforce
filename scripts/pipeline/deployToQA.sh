#!/bin/bash
set -e

# =============================================================================
# deployToQA.sh
# =============================================================================
# Deploys Salesforce components to a QA stage org without running tests.
#
# Usage:
#   ./scripts/pipeline/deployToQA.sh <stage-alias> <consumer-key> <username> <deploy-all-flag>
#
# Parameters:
#   stage-alias     - The org alias (e.g., qastagea, qastageb)
#   consumer-key    - JWT consumer key for authentication
#   username        - Username for the target org
#   deploy-all-flag - "true" to deploy all files, otherwise uses manifest
# =============================================================================

STAGE_ALIAS="$1"
CONSUMER_KEY="$2"
USERNAME="$3"
DEPLOY_ALL="$4"

if [ -z "$STAGE_ALIAS" ] || [ -z "$CONSUMER_KEY" ] || [ -z "$USERNAME" ]; then
    echo "Usage: $0 <stage-alias> <consumer-key> <username> <deploy-all-flag>"
    exit 1
fi

# SERVER_KEY must be set as an environment variable by the pipeline runner
if [ -z "$SERVER_KEY" ]; then
    echo "ERROR: SERVER_KEY environment variable is not set. Cannot decode JWT key."
    exit 1
fi

# Check if deployment is needed
if [ -f "manifest/no-deployment-flag.txt" ]; then
    echo "No Salesforce files changed. Skipping deployment as no changes are needed."
    exit 0
fi

# Determine deployment method based on manifest and deploy-all flag
if [ -f "manifest/changed-components.xml" ] && [ "$DEPLOY_ALL" != "true" ]; then
    DEPLOY=(--manifest manifest/changed-components.xml)
    echo "Deploying specific components from manifest file"
else
    DEPLOY=(-d force-app/main)
    echo "Deploying all files (DEPLOY_ALL=$DEPLOY_ALL or no manifest)"
fi

echo "Skipping tests for QA branch deployment."

# Extract server key
base64 -d <<< "$SERVER_KEY" > server.key
chmod 600 server.key

# JWT Authentication to QA Environment
sfdx force:auth:jwt:grant --client-id "$CONSUMER_KEY" --jwt-key-file server.key --username "$USERNAME" --alias "$STAGE_ALIAS"

# Deploy changes in QA org without tests
sf project deploy start --target-org "$STAGE_ALIAS" --ignore-conflicts "${DEPLOY[@]}" -w 180
