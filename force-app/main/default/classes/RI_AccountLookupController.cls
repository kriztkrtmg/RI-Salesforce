/**
 * @description Controller class for Account Lookup with Create LWC component.
 *              Provides search functionality for accounts with SOSL.
 * @author Renegade Insurance
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_AccountLookupController {
    private static final Integer MAX_RESULTS = 10;
    private static final Integer MAX_RECENT = 5;

    // Eligible record types for account search (without VRNA__ prefix)
    private static final Set<String> ELIGIBLE_RECORD_TYPES = new Set<String>{
        'Individual_Account_Customer',
        'Individual_Account_Suspect_Prospect',
        'Business_Account_Customer',
        'Business_Account_Suspect_Prospect'
    };

    private static final Set<String> BASE_FIELDS = new Set<String>{
        'Id',
        'Name',
        'RecordType.Name',
        'RecordType.DeveloperName',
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
     * @description Builds the record type filter clause for queries
     * @return String with the IN clause for eligible record types
     */
    private static String buildRecordTypeFilter() {
        List<String> quotedTypes = new List<String>();
        for (String rt : ELIGIBLE_RECORD_TYPES) {
            quotedTypes.add('\'' + rt + '\'');
        }
        return 'RecordType.DeveloperName IN (' + String.join(quotedTypes, ', ') + ')';
    }

    /**
     * @description Searches for accounts matching the search term using SOSL
     * @param searchTerm The search term to find accounts
     * @param subtitleField The field to include for subtitle display (optional)
     * @return List of matching Account records filtered by eligible record types
     */
    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm, String subtitleField) {
        if (String.isBlank(searchTerm) || searchTerm.length() < 2) {
            return new List<Account>();
        }

        String sanitizedTerm = String.escapeSingleQuotes(searchTerm.trim());
        String fieldList = buildFieldList(subtitleField);
        String recordTypeFilter = buildRecordTypeFilter();

        // Build SOSL query with record type filter
        String soslQuery =
            'FIND \'' +
            sanitizedTerm +
            '*\' IN NAME FIELDS ' +
            'RETURNING Account(' +
            fieldList +
            ' WHERE ' +
            recordTypeFilter +
            ' AND IsDeleted = false ORDER BY Name LIMIT ' +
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
            ' FROM Account WHERE Name LIKE :likePattern AND ' +
            recordTypeFilter +
            ' AND IsDeleted = false ORDER BY Name LIMIT ' +
            MAX_RESULTS;

        return Database.query(soqlQuery);
    }

    /**
     * @description Gets recently viewed accounts for the current user
     * @param subtitleField The field to include for subtitle display (optional)
     * @return List of recently viewed Account records filtered by eligible record types
     */
    @AuraEnabled(cacheable=true)
    public static List<Account> getRecentAccounts(String subtitleField) {
        String fieldList = buildFieldList(subtitleField);
        String recordTypeFilter = buildRecordTypeFilter();

        try {
            // Get recently viewed account IDs first
            List<RecentlyViewed> recentlyViewed = [
                SELECT Id
                FROM RecentlyViewed
                WHERE Type = 'Account'
                WITH USER_MODE
                ORDER BY LastViewedDate DESC
                LIMIT 20
            ];

            if (recentlyViewed.isEmpty()) {
                // No recently viewed accounts, return fallback with record type filter
                String fallbackQuery =
                    'SELECT ' +
                    fieldList +
                    ' FROM Account WHERE ' +
                    recordTypeFilter +
                    ' ORDER BY LastModifiedDate DESC LIMIT ' +
                    MAX_RECENT +
                    ' WITH USER_MODE';
                return Database.query(fallbackQuery);
            }

            // Extract IDs from RecentlyViewed (the Id IS the Account Id)
            Set<Id> recentAccountIds = new Set<Id>();
            for (RecentlyViewed rv : recentlyViewed) {
                recentAccountIds.add(rv.Id);
            }

            // Get accounts with record type filter
            String query =
                'SELECT ' +
                fieldList +
                ' FROM Account WHERE Id IN :recentAccountIds AND ' +
                recordTypeFilter +
                ' ORDER BY Name LIMIT ' +
                MAX_RECENT;
            return Database.query(query);
        } catch (Exception e) {
            // Fallback if RecentlyViewed query fails
            String fallbackQuery =
                'SELECT ' +
                fieldList +
                ' FROM Account WHERE ' +
                recordTypeFilter +
                ' ORDER BY LastModifiedDate DESC LIMIT ' +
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
            SELECT Id, Name, RecordType.Name, RecordType.DeveloperName, BillingCity, BillingState
            FROM Account
            WHERE Id = :accountId
            WITH USER_MODE
            LIMIT 1
        ];

        return accounts.isEmpty() ? null : accounts[0];
    }
}
