/**
 * @description Controller class for Account Lookup with Create LWC component.
 *              Provides search functionality for accounts with SOSL.
 * @author Renegade Insurance
 */
public with sharing class RI_AccountLookupController {
    private static final Integer MAX_RESULTS = 10;
    private static final Integer MAX_RECENT = 5;

    /**
     * @description Searches for accounts matching the search term using SOSL
     * @param searchTerm The search term to find accounts
     * @param subtitleField The field to include for subtitle display (optional)
     * @return List of matching Account records
     */
    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm, String subtitleField) {
        if (String.isBlank(searchTerm) || searchTerm.length() < 2) {
            return new List<Account>();
        }

        // Sanitize search term for SOSL
        String sanitizedTerm = String.escapeSingleQuotes(searchTerm.trim());

        // Build the query fields - always include Phone, Email, BillingCity, and BillingState for display
        Set<String> fieldSet = new Set<String>{
            'Id',
            'Name',
            'RecordType.Name',
            'Phone',
            'VRNA__Email__c',
            'BillingCity',
            'BillingStateCode'
        };
        if (String.isNotBlank(subtitleField)) {
            fieldSet.add(subtitleField);
        }

        String fieldList = String.join(new List<String>(fieldSet), ', ');

        // Build SOSL query
        String soslQuery =
            'FIND \'' +
            sanitizedTerm +
            '*\' IN NAME FIELDS ' +
            'RETURNING Account(' +
            fieldList +
            ' WHERE IsDeleted = false ORDER BY Name LIMIT ' +
            MAX_RESULTS +
            ')';

        List<List<SObject>> searchResults = Search.query(soslQuery);

        if (!searchResults.isEmpty() && !searchResults[0].isEmpty()) {
            return (List<Account>) searchResults[0];
        }

        // Fallback to SOQL LIKE query if SOSL returns no results
        String likePattern = '%' + sanitizedTerm + '%';
        String soqlQuery =
            'SELECT ' +
            fieldList +
            ' FROM Account WHERE Name LIKE :likePattern AND IsDeleted = false ORDER BY Name LIMIT ' +
            MAX_RESULTS;

        return Database.query(soqlQuery);
    }

    /**
     * @description Gets recently viewed accounts for the current user
     * @param subtitleField The field to include for subtitle display (optional)
     * @return List of recently viewed Account records
     */
    @AuraEnabled(cacheable=true)
    public static List<Account> getRecentAccounts(String subtitleField) {
        // Build the query fields - always include Phone, Email, BillingCity, and BillingState for display
        Set<String> fieldSet = new Set<String>{
            'Id',
            'Name',
            'RecordType.Name',
            'Phone',
            'VRNA__Email__c',
            'BillingCity',
            'BillingStateCode'
        };
        if (String.isNotBlank(subtitleField)) {
            fieldSet.add(subtitleField);
        }

        String fieldList = String.join(new List<String>(fieldSet), ', ');

        // Get recently viewed accounts
        String query =
            'SELECT ' +
            fieldList +
            ' FROM Account WHERE Id IN ' +
            '(SELECT RecordId FROM RecentlyViewed WHERE Type = \'Account\' ORDER BY LastViewedDate DESC LIMIT ' +
            MAX_RECENT +
            ') ' +
            'ORDER BY Name LIMIT ' +
            MAX_RECENT;

        try {
            return Database.query(query);
        } catch (Exception e) {
            // Fallback if RecentlyViewed query fails
            String fallbackQuery =
                'SELECT ' +
                fieldList +
                ' FROM Account WHERE IsDeleted = false ORDER BY LastModifiedDate DESC LIMIT ' +
                MAX_RECENT;
            return Database.query(fallbackQuery);
        }
    }

    /**
     * @description Gets a single account by Id
     * @param accountId The Id of the account to retrieve
     * @return The Account record or null if not found
     */
    @AuraEnabled(cacheable=true)
    public static Account getAccountById(String accountId) {
        if (String.isBlank(accountId)) {
            return null;
        }

        List<Account> accounts = [
            SELECT Id, Name, RecordType.Name, BillingCity, BillingState
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        return accounts.isEmpty() ? null : accounts[0];
    }
}
