#!/bin/bash

if [ $# -lt 3 ]; then
  echo "Insufficient arguments provided. Please pass at least three arguments."
else
  echo "Argument 1: $1"
  echo "Argument 2: $2"
  echo "Argument 3: $3"
fi