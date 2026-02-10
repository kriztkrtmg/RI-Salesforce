/**
 * @description Bidirectional sync between Account and Contact for Primary Contacts
 * @author Prakash Kafle
 * @date 2026-01-22
 */
public with sharing class RI_AccountContactSyncHandler {
    
    // Recursion prevention flags
    private static Boolean isProcessingContactToAccount = false;
    private static Boolean isProcessingAccountToContact = false;
    
    // ========================================
    // Primary Contact Management
    // ========================================
    
    /**
     * @description Ensures only one primary contact per account
     * Handles both INSERT (new contact marked as primary) and UPDATE (existing contact becoming primary)
     * @param current List of Contact records
     * @param historyMap Map of old Contact records (null for insert)
     */
    public static void handlePrimaryContactChange(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Contact> becomingPrimary = RI_PrimaryContactManager.identifyBecomingPrimaryContacts(
            (List<Contact>) current,
            (Map<Id, Contact>) historyMap
        );
        
        if (becomingPrimary.isEmpty()) {
            return;
        }
        
        Set<Id> accountIds = new Set<Id>();
        Set<Id> newPrimaryContactIds = new Set<Id>();
        for (Contact con : becomingPrimary) {
            accountIds.add(con.AccountId);
            newPrimaryContactIds.add(con.Id);
        }
        
        RI_PrimaryContactManager.unmarkOldPrimaryContacts(accountIds, newPrimaryContactIds);
        syncNewPrimaryContactToAccount(becomingPrimary);
    }
    
    /**
     * @description Syncs contact to account when it becomes primary
     * @param contacts List of contacts that just became primary
     */
    public static void syncNewPrimaryContactToAccount(List<Contact> contacts) {
        if (contacts.isEmpty() || isProcessingContactToAccount) {
            return;
        }
        
        Map<Id, Contact> primaryContacts = RI_PrimaryContactManager.filterPrimaryContacts(contacts);
        syncContactToAccountInternal(primaryContacts);
    }
    
    // ========================================
    // Direction 1: Contact → Account Sync
    // ========================================
    
    /**
     * @description Syncs Primary Contact fields to Account when Contact changes
     * @param current List of Contact records
     * @param historyMap Map of old Contact records by ID (null for insert)
     */
    public static void syncPrimaryContactToAccount(List<SObject> current, Map<Id, SObject> historyMap) {
        if (isProcessingContactToAccount) {
            return;
        }
        
        List<Contact> scope;
        
        // INSERT: Use all contacts (no old values to compare)
        // UPDATE: Only use contacts where sync fields actually changed
        if (historyMap == null) {
            scope = (List<Contact>) current;
        } else {
            scope = (List<Contact>) TF_TriggerScopeUtils.getScopeRecords(
                current,
                historyMap,
                RI_AccountContactMapper.getContactSyncFields(),
                TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
            );
        }
        
        if (scope.isEmpty()) {
            return;
        }
        
        Map<Id, Contact> primaryContacts = RI_PrimaryContactManager.filterPrimaryContacts(scope);
        syncContactToAccountInternal(primaryContacts);
    }
    
    /**
     * @description Internal method to sync contacts to accounts (reduces duplication)
     * @param primaryContacts Map of Account ID to primary Contact
     */
    private static void syncContactToAccountInternal(Map<Id, Contact> primaryContacts) {
        if (primaryContacts.isEmpty()) {
            return;
        }
        
        Map<Id, Account> accountsMap = queryRelatedAccounts(primaryContacts.keySet());
        List<Account> accountsToUpdate = RI_AccountContactMapper.buildAccountUpdates(primaryContacts, accountsMap);
        updateAccounts(accountsToUpdate);
    }
    
    /**
     * @description Queries related accounts for given account IDs
     * @param accountIds Set of Account IDs to query
     * @return Map of Account records
     */
    private static Map<Id, Account> queryRelatedAccounts(Set<Id> accountIds) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return new Map<Id, Account>();
        }
        
        return new Map<Id, Account>([
            SELECT Id,
                   VRNA__First_Name__c,
                   VRNA__Last_Name__c,
                   VRNA__Email__c,
                   Phone,
                   VRNA__Cell_Phone__c,
                   BillingStreet,
                   BillingCity,
                   BillingState,
                   BillingStateCode,
                   BillingPostalCode,
                   BillingCountry,
                   BillingCountryCode
            FROM Account
            WHERE Id IN :accountIds
        ]);
    }
    
    /**
     * @description Performs DML update on accounts with partial success
     * @param accountsToUpdate List of accounts to update
     */
    private static void updateAccounts(List<Account> accountsToUpdate) {
        if (accountsToUpdate.isEmpty() || !Schema.sObjectType.Account.isUpdateable()) {
            return;
        }
        
        try {
            isProcessingContactToAccount = true;
            Database.SaveResult[] results = Database.update(accountsToUpdate, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    Logger.error(
                        'Failed to sync Account: ' + accountsToUpdate[i].Id + ' - ' + results[i].getErrors()[0].getMessage()
                    );
                }
            }
        } finally {
            isProcessingContactToAccount = false;
            Logger.saveLog();
        }
    }
    
    
    // ========================================
    // Direction 2: Account → Contact Sync
    // ========================================
    
    /**
     * @description Syncs Account fields to Primary Contact when Account changes
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID
     */
    public static void syncAccountToPrimaryContact(List<SObject> current, Map<Id, SObject> historyMap) {
        if (isProcessingAccountToContact) {
            return;
        }
        
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            RI_AccountContactMapper.getAccountSyncFields(),
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );
        
        if (scope.isEmpty()) {
            return;
        }
        
        Set<Id> accountIds = new Set<Id>();
        for (Account acc : scope) {
            accountIds.add(acc.Id);
        }
        
        Map<Id, Contact> primaryContactsMap = RI_PrimaryContactManager.queryPrimaryContacts(accountIds);
        List<Contact> contactsToUpdate = RI_AccountContactMapper.buildContactUpdates(scope, primaryContactsMap);
        updateContacts(contactsToUpdate);
    }
    
    /**
     * @description Performs DML update on contacts with partial success
     * @param contactsToUpdate List of contacts to update
     */
    private static void updateContacts(List<Contact> contactsToUpdate) {
        if (contactsToUpdate.isEmpty() || !Schema.sObjectType.Contact.isUpdateable()) {
            return;
        }
        
        try {
            isProcessingAccountToContact = true;
            Database.SaveResult[] results = Database.update(contactsToUpdate, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    Logger.error(
                        'Failed to sync Contact: ' + contactsToUpdate[i].Id + ' - ' + results[i].getErrors()[0].getMessage()
                    );
                }
            }
        } finally {
            isProcessingAccountToContact = false;
            Logger.saveLog();
        }
    }
}