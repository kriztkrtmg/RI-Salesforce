# update-pipeline-status.sh

#!/bin/bash

# Set your repository variables
REPO_OWNER="your-repo-owner"
REPO_SLUG="your-repo-slug"
PIPELINE_UUID="$BITBUCKET_PIPELINE_UUID"
STATUS=$1
BITBUCKET_USERNAME="your-bitbucket-username"
BITBUCKET_APP_PASSWORD="your-bitbucket-app-password"

# Update the pipeline status using the Bitbucket API
curl -u "tridev.rai@renegadeinsurance.com:?#"icgPNxC6W7LT" \
  -X PUT "https://api.bitbucket.org/2.0/repositories/pellishrenegade/salesforce-veruna/pipelines/61193df7-c1fd-4c9e-9905-d66a4ce937e5" \
  -H "Content-Type: application/json" \
  -d "{\"state\": {\"name\": \"SUCCESS\"}}"



  curl -u tridev.rai@renegadeinsurance.com:?#"icgPNxC6W7LT
  -X PUT \
  -H "Content-Type: application/json" 
  -d '{"state": {"name": "SUCCESS"}}'
  https://api.bitbucket.org/2.0/repositories/pellishrenegade/salesforce-veruna/pipelines/61193df7-c1fd-4c9e-9905-d66a4ce937e5
