#!/bin/bash

# Default values
BITBUCKET_EXIT_CODE=1
SERVER_KEY=""
CONSUMERKEY_VAL2=""
USERNAME_VAL2=""
CONSUMERKEY_VAL3=""
USERNAME_VAL3=""
TEST_OUTPUT1=""




#constants
FORCE_APP_PATH="/force-app/main"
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
   fi

    local targetAliasOrg="VAL"$counter
    local test_output="test_output"$counter.txt

    echo "consumerkey $consumerkey"
    echo "username $username"
    echo "targetAliasOrg $targetAliasOrg"


    # Decode the server key
    base64 -d <<< $SERVER_KEY > server.key
    # JWT Authentication to Val org
    sfdx force:auth:jwt:grant --client-id $consumerkey --jwt-key-file server.key --username $username --alias $targetAliasOrg
    # Run Unit tests in Val org
    echo "Start Testing in $targetAliasOrg"
    sf apex run test -c -l RunLocalTests --target-org $targetAliasOrg -r human -w 60 -y | tee $test_output
    echo "Completed Testing in $targetAliasOrg"
    # Validate changes in Val org
    echo "Start Deploying in $targetAliasOrg"
    sfdx force:source:deploy --target-org $targetAliasOrg -p "$FORCE_APP_PATH" -c -w 30
}

if [ $# -lt 5 ]; then
  echo "Insufficient arguments provided. Please pass at least 5 arguments."
else
  SERVER_KEY=$1
  CONSUMERKEY_VAL2=$2
  USERNAME_VAL2=$3
  CONSUMERKEY_VAL3=$4
  USERNAME_VAL3=$5
  FIRST_ORG_BUSY=$6

  echo "I am here"
fi


# Initialize the counter variable
counter=2

# Infinite loop to simulate do-while loop behavior
while true; do
  echo "counter value before increment $counter"
  echo "Busy value is $FIRST_ORG_BUSY"


  file="test_output$((counter - 1)).txt"
  tail -n 5 "$file" 

  # Check if the output file contains the specific string and counter is within limit
  if [[ $FIRST_ORG_BUSY -eq 1 || ($counter -le 3 && $(grep -iq "This test is already in the execution queue. "test_output"$((counter-1))".txt)) ]]; then
    echo "Validation Failed in Org with userName $USERNAME_VAL$((counter - 1))"

    FIRST_ORG_BUSY=0
    # Call the function to authenticate and run tests with the current counter
    authenticate_and_run_tests "$counter"

    # Increment the counter
    ((counter++))
    echo "counter value after increment $counter"
  else
    # Exit the loop if the condition is not met
    break
  fi
done

echo "All operations completed successfully. ha ha ha"