@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
public class RI_UpdateCompanyBatch implements Database.Batchable<sObject>, Database.Stateful {

    Map<String, Id> accountMap = new Map<String, Id>();
    Map<String, Id> recordTypeMap = new Map<String, Id>();
    
    List<Partner__c> partnersToUpdate = new List<Partner__c>();
    List<Account> accountsToUpdate = new List<Account>();
    
    Set<String> CompanySet = new Set<String>(); // Use a Set to ensure uniqueness

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query for Partner__c records where Legacy_CompanyId__c is not null
        return Database.getQueryLocator('SELECT Id, Legacy_CompanyId__c, Company__c FROM Partner__c WHERE Legacy_CompanyId__c != null');
    }

    public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
        // Populate accountMap with Account records based on Legacy_AccountId__c
        Set<String> legacyAccountIds = new Set<String>();
        for (Partner__c partner : scope) {
            legacyAccountIds.add(partner.Legacy_CompanyId__c);
        }

        // Query for Account records where Legacy_AccountId__c is in the legacyAccountIds set
        for (Account acc : [SELECT Id, Legacy_AccountId__c FROM Account WHERE Legacy_AccountId__c IN :legacyAccountIds]) {
            accountMap.put(acc.Legacy_AccountId__c, acc.Id);
        }

        // Iterate through Partner__c records and update Company__c field
        for (Partner__c partner : scope) {
            Id accountId = accountMap.get(partner.Legacy_CompanyId__c);
            if (accountId != null) {
                CompanySet.add(accountId);
                partner.Company__c = accountId;
                partnersToUpdate.add(partner);
            }
        }
        // Query for RecordType Id of Referral_Partner
        for (RecordType rt : [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Referral_Partner']) {
            recordTypeMap.put(rt.DeveloperName, rt.Id);
        }
        String referralPartnerDeveloperName = 'Referral_Partner';
        Id referralPartnerRecordTypeId = recordTypeMap.get(referralPartnerDeveloperName);
        
        System.debug('Relevant Company Ids: ' + CompanySet);
        // Set RecordTypeId and add to the list for update
        List<Account> accountListA = [SELECT Id, RecordTypeId FROM Account WHERE Id IN :CompanySet AND RecordTypeId != :referralPartnerRecordTypeId];
        System.debug('The account List is : ' + JSON.serialize(accountListA));
        for (Account acc : accountListA) {
            acc.RecordTypeId = referralPartnerRecordTypeId;
            accountsToUpdate.add(acc);
            System.debug('The accountsToUpdate is : ' + JSON.serialize(accountsToUpdate));
        }
        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }

        if (!partnersToUpdate.isEmpty()) {
            update partnersToUpdate;
        }

    }
    
    public void finish(Database.BatchableContext bc) {
        // Perform any post-processing logic if needed
    }
}