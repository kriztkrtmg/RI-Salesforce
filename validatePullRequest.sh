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
authenticate_and_validate() {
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
    local validation_output="validation_output"$counter".txt"
    touch "$validation_output"
    chmod 666 "$validation_output"
    echo "Preserving the validation output from $targetAliasOrg into -> $validation_output"

    # Decode the server key
    base64 -d <<< $SERVER_KEY > server.key
    # JWT Authentication to Val org
    sfdx force:auth:jwt:grant --client-id $consumerkey --jwt-key-file server.key --username $username --alias $targetAliasOrg
    
    # Validate deployment with tests in one command
    echo "Start Validation with Tests in $targetAliasOrg"
    sf project deploy validate -d "$FORCE_APP_PATH" --target-org $targetAliasOrg -l RunLocalTests -w 30 > $validation_output 2>&1
    
    # Check if the command succeeded  
    if [ $? -eq 0 ]; then
      echo "Validation successful in $targetAliasOrg"
      cat $validation_output
      exit 0
    else
      echo "Error: Validation failed in $targetAliasOrg due to:"
      cat $validation_output
      # Add more specific error messages
      if grep -iq "This test is already in the execution queue." $validation_output; then
        echo "Tests are already running in this org, trying next org..."
        return 1
      elif grep -iq "Status: Failed" $validation_output; then
        echo "Deployment validation failed, check the output above for details"
        exit 1
      else
        echo "Unknown error occurred during validation"
        exit 1
      fi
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
  echo "Attempting validation in organization #$counter"
  
  # Check if we've exceeded our retry limit
  if [[ $counter -le 4 ]]; then
    # Only proceed to next org if previous had tests in queue
    if [[ $counter -eq 2 ]] || grep -iq "This test is already in the execution queue." validation_output$((counter - 1)).txt; then
      # Call the function to authenticate and validate with the current counter
      authenticate_and_validate "$counter"
      # Increment the counter regardless of outcome
      ((counter++))
    else
      exit 1
    fi
  else
    echo "Error: All validation orgs are busy. Please initiate pipeline after completion of any in-progress pipelines"
    exit 1
  fi
done
echo "All operations completed successfully."