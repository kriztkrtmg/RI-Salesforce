/**
 * @description Controller class for Account Lookup with Create LWC component.
 *              Provides search functionality for accounts with SOSL.
 * @author Renegade Insurance
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_AccountLookupController {
    private static final Integer MAX_RESULTS = 10;
    private static final Integer MAX_RECENT = 5;
    private static final Set<String> BASE_FIELDS = new Set<String>{
        'Id',
        'Name',
        'RecordType.Name',
        'Phone',
        'VRNA__Email__c',
        'BillingCity',
        'BillingStateCode'
    };

    /**
     * @description Builds the field list for Account queries
     * @param subtitleField Optional field to include in the query
     * @return Comma-separated string of field names
     */
    private static String buildFieldList(String subtitleField) {
        Set<String> fieldSet = new Set<String>(BASE_FIELDS);
        if (String.isNotBlank(subtitleField)) {
            fieldSet.add(subtitleField);
        }
        return String.join(new List<String>(fieldSet), ', ');
    }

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

        String sanitizedTerm = String.escapeSingleQuotes(searchTerm.trim());
        String fieldList = buildFieldList(subtitleField);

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
        String fieldList = buildFieldList(subtitleField);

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
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        return accounts.isEmpty() ? null : accounts[0];
    }
}
