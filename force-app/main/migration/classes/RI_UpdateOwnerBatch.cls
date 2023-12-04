@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock, PMD.AvoidDeeplyNestedIfStmts' )
public class RI_UpdateOwnerBatch implements Database.Batchable<SObject> {
    private String objectName;

    public RI_UpdateOwnerBatch(String objectName) {
        this.objectName = objectName;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Use the Legacy_OwnerId__c values to query the object_name__c records
        String query = 'SELECT Id, Legacy_OwnerId__c, OwnerId FROM ' + objectName + ' WHERE Legacy_OwnerId__c != null';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<SObject> recordsToUpdate = new List<SObject>();

        // Query for the Old_UserId__c values from UserMap__c
        Map<String, String> userIdMap = new Map<String, String>();
        Set<String> oldUserIds = new Set<String>();
        Set<String> newUserIds = new Set<String>();
        for (UserMap__c userMap : [SELECT New_UserId__c, Old_UserId__c FROM UserMap__c]) {
            userIdMap.put(userMap.Old_UserId__c, userMap.New_UserId__c);
            oldUserIds.add(String.valueOf(userMap.Old_UserId__c)); // Convert to String
            newUserIds.add(String.valueOf(userMap.New_UserId__c)); // Convert to String
        }

        // Query for additional fields (VRNA__Agency__c and VRNA__Branch__c) from User
        Map<String, User> userFieldsMap = new Map<String, User>();
        if (objectName == 'VRNA__Policy__c' && !oldUserIds.isEmpty()) {
            for (User user : [SELECT Id, Email, VRNA__Agency__c, VRNA__Branch__c FROM User WHERE Id IN :newUserIds]) {
                userFieldsMap.put(user.Id, user);
            }
        }

        // Iterate through the records and collect updates
        for (SObject obj : scope) {
            // Ensure the Legacy_OwnerId__c value is not null before attempting to retrieve a corresponding New_UserId__c
            if (obj.get('Legacy_OwnerId__c') != null) {
                String newUserId = userIdMap.get(String.valueOf(obj.get('Legacy_OwnerId__c')));
                if (newUserId != null) {
                    obj.put('OwnerId', newUserId);

                    // Set additional fields from User object
                    if (objectName == 'VRNA__Policy__c') {
                        User userFields = userFieldsMap.get(newUserId);
                        if (userFields != null) {
                            obj.put('VRNA__Agency__c', userFields.VRNA__Agency__c);
                            obj.put('VRNA__Branch__c', userFields.VRNA__Branch__c);
                        }
                    }

                    recordsToUpdate.add(obj);
                }
            }
        }

        // Update the records in a single DML operation
        if (!recordsToUpdate.isEmpty()) {
            update recordsToUpdate;
        }
    }

    public void finish(Database.BatchableContext bc) {
        // Execute any post-processing logic if needed
    }
}