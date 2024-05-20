#!/bin/bash

# Initialize variables
ARGUMENT1=""
ARGUMENT2=""
ARGUMENT3=""

# Parse command-line options
while getopts ":a1:a2:a3:" opt; do
  case ${opt} in
    a1 )
      ARGUMENT1="$OPTARG"
      ;;
    a2 )
      ARGUMENT2="$OPTARG"
      ;;
    a3 )
      ARGUMENT3="$OPTARG"
      ;;
    \? )
      echo "Invalid option: $OPTARG" 1>&2
      exit 1
      ;;
    : )
      echo "Option -$OPTARG requires an argument." 1>&2
      exit 1
      ;;
  esac
done
shift $((OPTIND -1))

# Output the parsed arguments
echo "Argument 1: $ARGUMENT1"
echo "Argument 2: $ARGUMENT2"
echo "Argument 3: $ARGUMENT3"
