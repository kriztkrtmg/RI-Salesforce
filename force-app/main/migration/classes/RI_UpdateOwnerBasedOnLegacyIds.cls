@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock, PMD.AvoidDeeplyNestedIfStmts' )
public class RI_UpdateOwnerBasedOnLegacyIds implements Database.Batchable<SObject> {
    private String objectName;
    private List<String> legacyOwnerIds;

    public RI_UpdateOwnerBasedOnLegacyIds(String objectName, List<String> legacyOwnerIds) {
        this.objectName = objectName;
        this.legacyOwnerIds = legacyOwnerIds;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Legacy_OwnerId__c, OwnerId FROM ' + objectName + ' WHERE Legacy_OwnerId__c IN :legacyOwnerIds';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        Set<Id> oldUserIds = new Set<Id>();
        Map<Id, String> userIdMap = new Map<Id, String>();
        Map<Id, User> userFieldsMap = new Map<Id, User>();
        List<SObject> recordsToUpdate = new List<SObject>();

        for (UserMap__c userMap : [SELECT New_UserId__c, Old_UserId__c FROM UserMap__c WHERE Old_UserId__c IN :legacyOwnerIds]) {
            userIdMap.put(userMap.Old_UserId__c, userMap.New_UserId__c);
            oldUserIds.add(userMap.Old_UserId__c);
        }

        if (objectName == 'VRNA__Policy__c' && !oldUserIds.isEmpty()) {
            for (User user : [SELECT Id, Email, VRNA__Agency__c, VRNA__Branch__c FROM User WHERE Id IN :oldUserIds]) {
                userFieldsMap.put(user.Id, user);
            }
        }

        for (SObject obj : scope) {
            Id legacyOwnerId = (Id)obj.get('Legacy_OwnerId__c');
            
            if (legacyOwnerId != null) {
                String newUserId = userIdMap.get(legacyOwnerId);
                
                if (newUserId != null) {
                    obj.put('OwnerId', newUserId);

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

        if (!recordsToUpdate.isEmpty()) {
            update recordsToUpdate;
        }
    }

    public void finish(Database.BatchableContext bc) {
        // Execute any post-processing logic if needed
    }
}