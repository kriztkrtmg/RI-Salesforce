/**
 * @description Handles field mapping between Account and Contact using map configuration
 * @author Prakash Kafle
 * @date 2026-01-22
 */
public with sharing class RI_AccountContactMapper {
    
    // Field mapping dictionary: Contact Field → Account Field
    private static final Map<String, String> FIELD_MAPPINGS = new Map<String, String>{
        // Personal Information
        'FirstName' => 'VRNA__First_Name__c',
        'LastName' => 'VRNA__Last_Name__c',
        'Email' => 'VRNA__Email__c',
        // Phone Numbers
        'Phone' => 'Phone',
        'MobilePhone' => 'VRNA__Cell_Phone__c',
        // Address Mappings
        'MailingStreet' => 'BillingStreet',
        'MailingCity' => 'BillingCity',
        'MailingState' => 'BillingState',
        'MailingStateCode' => 'BillingStateCode',
        'MailingPostalCode' => 'BillingPostalCode',
        'MailingCountry' => 'BillingCountry',
        'MailingCountryCode' => 'BillingCountryCode'
    };
    
    /**
     * @description Maps Contact fields to Account fields using dynamic field access
     * @param con Contact record
     * @param acc Account record to update
     */
    public static void mapContactToAccount(Contact con, Account acc) {
        for (String contactField : FIELD_MAPPINGS.keySet()) {
            String accountField = FIELD_MAPPINGS.get(contactField);
            Object value = con.get(contactField);
            if (value != null && String.valueOf(value).trim() != '') {
                acc.put(accountField, value);
            }

        }
    }
    
    /**
     * @description Maps Account fields to Contact fields using dynamic field access
     * @param acc Account record
     * @param con Contact record to update
     */
    public static void mapAccountToContact(Account acc, Contact con) {
        for (String contactField : FIELD_MAPPINGS.keySet()) {
            String accountField = FIELD_MAPPINGS.get(contactField);
            Object value = acc.get(accountField);
            if(value != null && String.valueOf(value).trim() != '') {
                con.put(contactField, value);
            }
        }
    }
    
    /**
     * @description Gets list of Contact fields used in sync
     * @return List of Contact field API names
     */
    public static List<String> getContactSyncFields() {
        return new List<String>(FIELD_MAPPINGS.keySet());
    }
    
    /**
     * @description Gets list of Account fields used in sync
     * @return List of Account field API names
     */
    public static List<String> getAccountSyncFields() {
        return new List<String>(FIELD_MAPPINGS.values());
    }
    
    /**
     * @description Builds list of accounts to update from contact changes
     * @param primaryContactsChanged Map of Account ID to Contact
     * @param accountsMap Map of Account records
     * @return List of accounts ready to update
     */
    public static List<Account> buildAccountUpdates(
        Map<Id, Contact> primaryContactsChanged,
        Map<Id, Account> accountsMap
    ) {
        List<Account> accountsToUpdate = new List<Account>();
        
        for (Id accountId : primaryContactsChanged.keySet()) {
            if (accountsMap.containsKey(accountId)) {
                Contact con = primaryContactsChanged.get(accountId);
                Account acc = accountsMap.get(accountId);
                mapContactToAccount(con, acc);
                accountsToUpdate.add(acc);
            }
        }
        
        return accountsToUpdate;
    }
    
    /**
     * @description Builds list of contacts to update from account changes
     * @param changedAccounts List of changed accounts
     * @param primaryContactsMap Map of primary contacts
     * @return List of contacts ready to update
     */
    public static List<Contact> buildContactUpdates(
        List<Account> changedAccounts,
        Map<Id, Contact> primaryContactsMap
    ) {
        List<Contact> contactsToUpdate = new List<Contact>();
        
        for (Account acc : changedAccounts) {
            if (primaryContactsMap.containsKey(acc.Id)) {
                Contact con = primaryContactsMap.get(acc.Id);
                mapAccountToContact(acc, con);
                contactsToUpdate.add(con);
            }
        }
        
        return contactsToUpdate;
    }
}