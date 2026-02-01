/**
 * @description Manages primary contact logic and queries
 * @author Prakash Kafle
 * @date 2026-01-22
 */
public with sharing class RI_PrimaryContactManager {
    
    // Bypass flag to skip validation during programmatic unmark
    private static Boolean bypassUnmarkValidation = false;
    
    /**
     * @description Identifies contacts becoming primary (flag changed from false/null to true)
     * @param newContacts New contact records
     * @param oldContactsMap Old contact records map (null for insert)
     * @return List of contacts becoming primary
     */
    public static List<Contact> identifyBecomingPrimaryContacts(
        List<Contact> newContacts,
        Map<Id, Contact> oldContactsMap
    ) {
        List<Contact> becomingPrimary = new List<Contact>();
        
        for (Contact newContact : newContacts) {
            // Handle null oldContactsMap (for insert operations)
            Contact oldContact = oldContactsMap != null ? oldContactsMap.get(newContact.Id) : null;
            
            // For new contacts (oldContact is null), check if IsPrimaryContact__c is true
            // For existing contacts, check if flag changed from false/null to true
            Boolean isBecomingPrimary = newContact.IsPrimaryContact__c == true && 
                                         (oldContact == null || oldContact.IsPrimaryContact__c != true);
            
            if (isBecomingPrimary) {
                becomingPrimary.add(newContact);
            }
        }
        
        return becomingPrimary;
    }
    
    /**
     * @description Unmarks old primary contacts for given accounts
     * @param accountIds Set of Account Ids
     * @param excludeContactIds Set of Contact Ids to exclude
     */
    public static void unmarkOldPrimaryContacts(Set<Id> accountIds, Set<Id> excludeContactIds) {
        if (accountIds.isEmpty()) {
            return;
        }
        
        if (!Schema.sObjectType.Contact.isAccessible() || 
            !Schema.sObjectType.Contact.isUpdateable()) {
            return;
        }
        
        List<Contact> oldPrimaries = [
            SELECT Id, IsPrimaryContact__c
            FROM Contact
            WHERE AccountId IN :accountIds
              AND IsPrimaryContact__c = true
              AND Id NOT IN :excludeContactIds
        ];
        
        for (Contact con : oldPrimaries) {
            con.IsPrimaryContact__c = false;
        }
        
        if (!oldPrimaries.isEmpty()) {
            try {
                bypassUnmarkValidation = true;
                update oldPrimaries;
            } finally {
                bypassUnmarkValidation = false;
            }
        }
    }
    
    /**
     * @description Filters contacts to only primary ones (no time check)
     * @param contacts List of contacts to filter
     * @return Map of Account ID to primary Contact
     */
    public static Map<Id, Contact> filterPrimaryContacts(List<Contact> contacts) {
        Map<Id, Contact> result = new Map<Id, Contact>();
        
        for (Contact con : contacts) {
            if (con.IsPrimaryContact__c == true && con.AccountId != null) {
                result.put(con.AccountId, con);
            }
        }
        
        return result;
    }
    
    /**
     * @description Queries ALL primary contacts for accounts (no time check)
     * @param accountIds Set of Account IDs
     * @return Map of Account ID to Primary Contact
     */
    public static Map<Id, Contact> queryPrimaryContacts(Set<Id> accountIds) {
        Map<Id, Contact> result = new Map<Id, Contact>();
        
        if (!Schema.sObjectType.Contact.isAccessible()) {
            return result;
        }
        
        for (Contact con : [
            SELECT Id, AccountId, FirstName, LastName, Email,
                   Phone, MobilePhone, MailingStreet, MailingCity,
                   MailingState, MailingStateCode, MailingPostalCode,
                   MailingCountry, MailingCountryCode
            FROM Contact
            WHERE AccountId IN :accountIds
              AND IsPrimaryContact__c = true
        ]) {
            result.put(con.AccountId, con);
        }
        
        return result;
    }
    /**
 * @description Validates that unmarking a primary contact won't leave the account without any primary
 * @param newContacts New contact records
 * @param oldContactsMap Old contact records map
 */
    public static void validatePrimaryContactUnmark(
        List<Contact> newContacts,
        Map<Id, Contact> oldContactsMap
    ) {
        // Skip validation if programmatic unmarks or insert
        if (bypassUnmarkValidation || oldContactsMap == null) {
            return;
        }

        // Step 1: Collect AccountIds for contacts being unmarked
        Set<Id> accountIdsToCheck = new Set<Id>();
        Map<Id, Contact> contactsBeingUnmarked = new Map<Id, Contact>();

        for (Contact con : newContacts) {
            Contact oldCon = oldContactsMap.get(con.Id);
            if (oldCon != null
                && oldCon.IsPrimaryContact__c
                && !con.IsPrimaryContact__c
                && con.AccountId != null) {
                accountIdsToCheck.add(con.AccountId);
                contactsBeingUnmarked.put(con.Id, con);
            }
        }

        if (accountIdsToCheck.isEmpty()) {
            return;
        }

        // Step 2: Query how many other primary contacts exist per account
        Map<Id, Integer> accountPrimaryCount = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT AccountId, COUNT(Id) cnt
            FROM Contact
            WHERE AccountId IN :accountIdsToCheck
            AND IsPrimaryContact__c = true
            AND Id NOT IN :contactsBeingUnmarked.keySet()
            GROUP BY AccountId
        ]) {
            accountPrimaryCount.put((Id) ar.get('AccountId'), (Integer) ar.get('cnt'));
        }

        // Step 3: Add errors for contacts that would leave the account without a primary
        for (Contact con : contactsBeingUnmarked.values()) {
            Integer remaining = accountPrimaryCount.get(con.AccountId);
            if (remaining == null || remaining == 0) {
                con.addError('Cannot unmark Primary Contact. At least one Primary Contact must exist on the Account. Please mark another contact as Primary first.');
            }
        }
    }
    /**
     * @description Validates that deleting a primary contact is not allowed
     * @param oldContacts List of contacts being deleted
     */
    public static void validatePrimaryContactDelete(List<Contact> oldContacts) {
        for (Contact con : oldContacts) {
            if (con.IsPrimaryContact__c == true) {
                con.addError('Cannot delete a Primary Contact. Please mark another contact as Primary first, then delete this contact.');
            }
        }
    }
}