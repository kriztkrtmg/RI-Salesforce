#$1 = validation org - consumer key
#$2 = server.key
#$3 = validation org's username
- sfdx force:auth:jwt:grant --client-id $1 --jwt-key-file $2 --username $3 --alias PR2
# Run Unit test Val org
- apex run test -c -l RunLocalTests --target-org PR2 -r human -w 60 -y
# Validate changes in Val org
- sfdx force:source:deploy --target-org PR2 -p "force-app/main" -c -w 30