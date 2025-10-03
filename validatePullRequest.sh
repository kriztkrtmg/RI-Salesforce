#!/bin/bash

# region Default values
SERVER_KEY=""
CONSUMERKEY_VAL2=""
USERNAME_VAL2=""
CONSUMERKEY_VAL3=""
USERNAME_VAL3=""
CONSUMERKEY_VAL4=""
USERNAME_VAL4=""
#end region Default values

#constants
FORCE_APP_PATH="force-app/main"
#contants

# Function to decode the server key and authenticate
authenticate_and_run_tests() {
   local counter="$1"
   local consumerkey=""
   local username=""

   if [[ $counter -eq 2 ]]; then
     consumerkey=$CONSUMERKEY_VAL2
     username=$USERNAME_VAL2
   elif [[ $counter -eq 3 ]]; then
     consumerkey=$CONSUMERKEY_VAL3
     username=$USERNAME_VAL3
   elif [[ $counter -eq 4 ]]; then
     consumerkey=$CONSUMERKEY_VAL4
     username=$USERNAME_VAL4
   fi
    local targetAliasOrg="VAL"$counter
    local test_output="test_output"$counter".txt"
    local deploy_output="deploy_output"$counter".txt"

    # Check if deployment is needed
    if [ -f "manifest/no-deployment-flag.txt" ]; then
      echo "✅ No Salesforce files changed. Skipping validation in $targetAliasOrg as no deployment is needed."
      echo "✅ Validation completed successfully - no deployment required."
      exit 0
    fi

    # Decode the server key
    base64 -d <<< $SERVER_KEY > server.key
    # JWT Authentication to Val org
    sfdx force:auth:jwt:grant --client-id $consumerkey --jwt-key-file server.key --username $username --alias $targetAliasOrg

    # Cleanup old flow versions before deployment
    echo "🧹 Cleaning up old flow versions in $targetAliasOrg..."
    chmod +x ./scripts/pipeline/cleanupOldFlows.sh
    ./scripts/pipeline/cleanupOldFlows.sh $targetAliasOrg

    # Determine deployment method based on manifest
    if [ -f "manifest/changed-components.xml" ]; then
      DEPLOY_SOURCE="manifest/changed-components.xml"
      DEPLOY="--manifest $DEPLOY_SOURCE --source-dir $FORCE_APP_PATH"
      echo "📦 Deploying specific components from manifest file"
    else
      DEPLOY_SOURCE="$FORCE_APP_PATH"
      DEPLOY="-d $DEPLOY_SOURCE"
      echo "📦 Deploying all files (no manifest available)"
    fi

    # Check if tests are needed
    if [ -f "manifest/no-test-flag.txt" ] || [ ! -f "manifest/changed-components.xml" ]; then
      echo "✅ No tests needed. Skipping tests in $targetAliasOrg and validating deployment only."
      touch "$deploy_output"
      chmod 666 "$deploy_output"
      echo "preserving the Deploy output from $targetAliasOrg into -> $deploy_output"
      sf project deploy start --target-org $targetAliasOrg $DEPLOY -c --dry-run -w 60 > $deploy_output 2>&1
      EXIT_CODE=1
      if grep -iq "Status: Succeeded" $deploy_output; then
        echo "Deployment validation succeeded"
        EXIT_CODE=0
      else
        echo "Deployment validation failed due to below reason:"
      fi
      cat $deploy_output
      exit $EXIT_CODE
    fi

    # Run tests if Apex files changed
    touch "$test_output"
    chmod 666 "$test_output"
    echo "preserving the test output from $targetAliasOrg into -> $test_output"
    touch "$deploy_output"
    chmod 666 "$deploy_output"
    echo "preserving the Deploy output from $targetAliasOrg into -> $deploy_output"

    # Run Unit tests in Val org
    echo "🧪 Start Testing in $targetAliasOrg"
    # Run the Salesforce command and capture output
    sf apex run test -c -l RunLocalTests --target-org $targetAliasOrg -r human -w 60 -y > $test_output 2>&1
    # Check if the command succeeded
    if [ $? -eq 0 ]; then
      echo "Test executed successfully"

      #region Deploy only when successful
      echo "Start Deploying in $targetAliasOrg"
      sf project deploy start --target-org $targetAliasOrg $DEPLOY -c --dry-run -w 60 > $deploy_output 2>&1
      # fail by default
      EXIT_CODE=1
      if grep -iq "Status: Succeeded" $deploy_output; then
        # success exit code
        echo "Deployment validation succeeded"
        EXIT_CODE=0
      else
        echo "Deployment validation failed due to below reason:"
      fi
      cat $deploy_output
      exit $EXIT_CODE
      #end region Deploy only when successful
    else
      echo "Error: Test failed in $targetAliasOrg due to"
      cat $test_output
    fi
}
if [ $# -lt 7 ]; then
  echo "Insufficient arguments provided. Please pass at least 7 arguments."
else
  SERVER_KEY=$1
  CONSUMERKEY_VAL2=$2
  USERNAME_VAL2=$3
  CONSUMERKEY_VAL3=$4
  USERNAME_VAL3=$5
  CONSUMERKEY_VAL4=$6
  USERNAME_VAL4=$7
fi

# Initialize the counter variable
counter=2

# Script starts here
while true; do
  echo "______________________________________________________________________________________________"
  echo "counter -> $counter"
  # Check if the output file contains the specific string and counter is within the limit
  if [[ $counter -le 4 ]]; then
    if grep -iq "This test is already in the execution queue." test_output$((counter - 1)).txt; then
      # Call the function to authenticate and run tests with the current counter
      authenticate_and_run_tests "$counter"
      # Increment the counter
      ((counter++))
    else
      exit 1
    fi
  else
    echo "Error: All Validation org are busy. Please initiate pipeline after completion of any In Progress pipelines"
    exit 1
  fi
done
echo "All operations completed successfully."