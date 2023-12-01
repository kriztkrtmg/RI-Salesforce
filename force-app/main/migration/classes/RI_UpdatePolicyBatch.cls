@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
public class RI_UpdatePolicyBatch implements Database.Batchable<sObject>, Database.Stateful {
    Map<String, Id> accountMap = new Map<String, Id>();
    List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

    public Database.QueryLocator start(Database.BatchableContext BC) {
        // Query for VRNA_Policy__c records where Legacy_AccountId__c is not null
        return Database.getQueryLocator([
            SELECT Id, VRNA__Account__c, Legacy_AccountId__c, Legacy_OpportunityId__c, Legacy_PolicyId__c, OwnerId, VRNA__Agency__c, VRNA__Branch__c
			FROM VRNA__Policy__c
			WHERE Legacy_AccountId__c != null AND VRNA__Account__c = null
			LIMIT 2500
        ]);
    }

    public void execute(Database.BatchableContext BC, List<VRNA__Policy__c> scope) {
        Set<String> legacyAccountIdsInScope = new Set<String>();
        Set<String> UserIdsInScope = new Set<String>();

        // Populate sets with relevant data
        for (VRNA__Policy__c policy : scope) {
            legacyAccountIdsInScope.add(policy.Legacy_AccountId__c);
            UserIdsInScope.add(policy.OwnerId);
        }

        //Query for additional fields (VRNA__Agency__c and VRNA__Branch__c) from User
        Map<String, User> userFieldsMap = new Map<String, User>();
        for (User user : [SELECT Id, VRNA__Agency__c, VRNA__Branch__c FROM User WHERE Id IN :UserIdsInScope]) {
            userFieldsMap.put(user.Id, user);
        }

        // Query for Account records where Legacy_AccountId__c is in the set
        for (Account acc : [SELECT Id, Legacy_AccountId__c FROM Account WHERE Legacy_AccountId__c IN :legacyAccountIdsInScope]) {
            accountMap.put(acc.Legacy_AccountId__c, acc.Id);
        }

        // Iterate through VRNA_Policy__c records and update VRNA__Account__c field
        for (VRNA__Policy__c policy : scope) {
            Id accountId = accountMap.get(policy.Legacy_AccountId__c);
            if (accountId != null) {
                VRNA__Policy__c updatedPolicy = new VRNA__Policy__c(Id = policy.Id, VRNA__Account__c = accountId);

                // Check and update additional fields
                if (policy.VRNA__Agency__c == null || policy.VRNA__Branch__c == null) {
                    User userFields = userFieldsMap.get(policy.OwnerId);
                    if (userFields != null) {
                        updatedPolicy.VRNA__Agency__c = userFields.VRNA__Agency__c;
                        updatedPolicy.VRNA__Branch__c = userFields.VRNA__Branch__c;
                    }
                }

                policiesToUpdate.add(updatedPolicy);
            }
        }

        // Perform bulk update
        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    public void finish(Database.BatchableContext BC) {
        // Perform any post-processing logic if needed
    }
}