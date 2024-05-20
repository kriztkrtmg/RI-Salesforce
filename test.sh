#!/bin/bash

# Check if arguments are provided
if [ $# -eq 0 ]; then
  echo "No arguments provided. Please pass one or more arguments."
else
  echo "Arguments provided:"
  for arg in "$@"; do
    echo "- $arg"
  done
fi