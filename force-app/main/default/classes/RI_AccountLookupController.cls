/**
 * @description Controller class for Account Lookup with Create LWC component.
 *              Provides search functionality for accounts with SOSL.
 * @author Ranjan Koirala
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

    private static final List<String> BASE_FIELDS_LIST = new List<String>{
        'Id',
        'Name',
        'RecordType.DeveloperName',
        'Phone',
        'VRNA__Email__c',
        'BillingCity',
        'BillingStateCode'
    };

    private static final String BASE_FIELDS_STRING = String.join(BASE_FIELDS_LIST, ', ');

    // Pre-built record type filter string for dynamic queries
    private static final String RECORD_TYPE_FILTER = initRecordTypeFilter();

    /**
     * @description Initializes the record type filter string once at class initialization
     * @return String with the IN clause for eligible record types
     */
    private static String initRecordTypeFilter() {
        List<String> quotedTypes = new List<String>();
        for (String rt : ELIGIBLE_RECORD_TYPES) {
            quotedTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
        }
        return 'RecordType.DeveloperName IN (' + String.join(quotedTypes, ', ') + ')';
    }

    /**
     * @description Searches for accounts matching the search term using SOQL LIKE
     * @param searchTerm The search term to find accounts
     * @param offset The number of records to skip (for pagination)
     * @return List of matching Account records filtered by eligible record types
     */
    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm, Integer offset) {
        if (String.isBlank(searchTerm) || searchTerm.length() < 2) {
            return new List<Account>();
        }

        try {
            String sanitizedTerm = String.escapeSingleQuotes(searchTerm);
            String likePattern = '%' + sanitizedTerm + '%';

            // Ensure offset is valid (non-negative)
            Integer validOffset = (offset != null && offset >= 0) ? offset : 0;

            String query =
                'SELECT ' +
                BASE_FIELDS_STRING +
                ' FROM Account WHERE Name LIKE \'' +
                likePattern +
                '\'' +
                ' AND ' +
                RECORD_TYPE_FILTER +
                ' WITH USER_MODE ORDER BY Name LIMIT ' +
                MAX_RESULTS +
                ' OFFSET ' +
                validOffset;

            return Database.query(query);
        } catch (Exception e) {
            throw new AuraHandledException('Error searching accounts: ' + e.getMessage());
        }
    }

    /**
     * @description Gets recently viewed accounts for the current user
     * @return List of recently viewed Account records filtered by eligible record types
     */
    @AuraEnabled(cacheable=true)
    public static List<Account> getRecentAccounts() {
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
            return new List<Account>();
        }

        // Extract IDs from RecentlyViewed (the Id IS the Account Id)
        Set<Id> recentAccountIds = new Set<Id>();
        for (RecentlyViewed rv : recentlyViewed) {
            recentAccountIds.add(rv.Id);
        }

        // Build IN clause for account IDs
        List<String> idStrings = new List<String>();
        for (Id accId : recentAccountIds) {
            idStrings.add('\'' + String.valueOf(accId) + '\'');
        }
        String idFilter = 'Id IN (' + String.join(idStrings, ', ') + ')';

        // Get accounts with record type filter
        String query =
            'SELECT ' +
            BASE_FIELDS_STRING +
            ' FROM Account WHERE ' +
            idFilter +
            ' AND ' +
            RECORD_TYPE_FILTER +
            ' WITH USER_MODE ORDER BY Name LIMIT ' +
            MAX_RECENT;
        return Database.query(query);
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
            SELECT Id, Name, RecordType.DeveloperName, Phone, VRNA__Email__c, BillingCity, BillingStateCode
            FROM Account
            WHERE Id = :accountId
            WITH USER_MODE
            LIMIT 1
        ];

        return accounts.isEmpty() ? null : accounts[0];
    }
}
