#!/bin/bash

# Default values
BITBUCKET_EXIT_CODE=1
SERVER_KEY=""

CONSUMERKEY_VAL2=""
USERNAME_VAL2=""
CONSUMERKEY_VAL3=""
USERNAME_VAL3=""

#./your_script.sh -s "YOUR_BASE64_ENCODED_SERVER_KEY" -c "YOUR_CONSUMER_KEY" -u "YOUR_USERNAME"


# Parse command-line arguments
while getopts ":s:c1:u1:c2:u2" opt; do
  case $opt in
    s) SERVER_KEY="$OPTARG"
    ;;
    c1) CONSUMERKEY_VAL2="$OPTARG"
    ;;
    u1) USERNAME_VAL2="$OPTARG"
    ;;
    c2) CONSUMERKEY_VAL3="$OPTARG"
    ;;
    u2) USERNAME_VAL3="$OPTARG"
    ;;
    \?) echo "Invalid option -$OPTARG" >&2
    ;;
  esac
done

echo "Hello" + $USERNAME_VAL2

echo "All operations completed successfully."
exit 0
