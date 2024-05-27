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
   fi

    local targetAliasOrg="VAL"$counter
    local test_output="test_output"$counter

    echo "test_output $test_output.txt"


    # Decode the server key
    base64 -d <<< $SERVER_KEY > server.key
    # JWT Authentication to Val org
    sfdx force:auth:jwt:grant --client-id $consumerkey --jwt-key-file server.key --username $username --alias $targetAliasOrg
    # Run Unit tests in Val org
    echo "Start Testing in $targetAliasOrg"
    pwd
    # file_path = "/opt/atlassian/pipelines/agent/build/test_output2.txt"
    touch test_output2.txt
    chmod 666 test_output2.txt

    # Check file permissions
    echo "Checking file permissions for test_output2.txt:"
    if [ -r test_output2.txt ]; then
      echo "- The file is readable."
    else
      echo "- The file is not readable."
    fi

    if [ -w test_output2.txt ]; then
      echo "- The file is writable."
    else
      echo "- The file is not writable."
    fi

    # Run the Salesforce command and capture output
    sf apex run test -c -l RunLocalTests --target-org $targetAliasOrg -r human -w 60 -y > test_output2.txt 2>&1

    # Check if the command succeeded
    if [ $? -eq 0 ]; then
      echo "Command executed successfully, output written to test_output2.txt"
    else
      echo "Error: Command failed, check test_output2.txt for details"
    fi
    
    echo "Completed Testing in $targetAliasOrg"

    echo "Using the ls to check permission..."
    ls -ld /opt/atlassian/pipelines/agent/build/
    ls test_output2.txt 
    echo "Completed ## Using the ls to check permission..."
    # Check the current user
    current_user=$(whoami)
    # Print the current user
    echo "You are running this script as: $current_user"
  
    #@Start from here some how this is not being saved.
    echo "Self Printed"
    head -n 5 test_output2.txt 

    if [ -f test_output2.txt ]; then
      echo "Output successfully saved to test_output2.txt"
      echo "Contents of test_output2.txt"
      cat test_output2.txt
    else
      echo "Failed to create test_output2.txt"
    fi    

    # Validate changes in Val org, @@TODO: do not deploy if test fails
    echo "Start Deploying in $targetAliasOrg"
    sfdx force:source:deploy --target-org $targetAliasOrg -p "$FORCE_APP_PATH" -c -w 30
}

if [ $# -lt 5 ]; then
  echo "Insufficient arguments provided. Please pass at least 6 arguments."
else
  SERVER_KEY=$1
  CONSUMERKEY_VAL2=$2
  USERNAME_VAL2=$3
  CONSUMERKEY_VAL3=$4
  USERNAME_VAL3=$5
  FIRST_ORG_BUSY=$6
fi


# Initialize the counter variable
counter=2

# Infinite loop to simulate do-while loop behavior
while true; do
  echo "counter value before increment $counter"
  echo "Busy value is $FIRST_ORG_BUSY"

  grep -i  "This test is already in" test_output$((counter - 1)).txt


  # Check if the output file contains the specific string and counter is within limit
  if [[ $FIRST_ORG_BUSY -eq 0 || ($counter -le 3 && $(grep -iq "This test is already in the execution queue." "test_output$((counter-1))".txt)) ]]; then
    #reset the first org busy
    FIRST_ORG_BUSY=1
    # Call the function to authenticate and run tests with the current counter
    authenticate_and_run_tests "$counter"

    # Increment the counter
    ((counter++))
  else
    # Exit the loop if the condition is not met
    break
  fi
done

echo "All operations completed successfully."