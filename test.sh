#!/bin/bash

# Default values
BITBUCKET_EXIT_CODE=1
SERVER_KEY=""
CONSUMERKEY_VAL2=""
USERNAME_VAL2=""
CONSUMERKEY_VAL3=""
USERNAME_VAL3=""

# Parse command-line arguments
while [[ $# -gt 0 ]]; do
  key="$1"

  case $key in
    -s)
    SERVER_KEY="$2"
    shift # past argument
    shift # past value
    ;;
    -c1)
    CONSUMERKEY_VAL2="$2"
    shift # past argument
    shift # past value
    ;;
    -u1)
    USERNAME_VAL2="$2"
    shift # past argument
    shift # past value
    ;;
    -c2)
    CONSUMERKEY_VAL3="$2"
    shift # past argument
    shift # past value
    ;;
    -u2)
    USERNAME_VAL3="$2"
    shift # past argument
    shift # past value
    ;;
    *)
    echo "Unknown option $1"
    exit 1
    ;;
  esac
done

echo "SERVER_KEY: $SERVER_KEY"
echo "CONSUMERKEY_VAL2: $CONSUMERKEY_VAL2"
echo "USERNAME_VAL2: $USERNAME_VAL2"
echo "CONSUMERKEY_VAL3: $CONSUMERKEY_VAL3"
echo "USERNAME_VAL3: $USERNAME_VAL3"