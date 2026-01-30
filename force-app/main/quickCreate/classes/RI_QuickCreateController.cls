/**
 * @description Controller class for Quick Create LWC component.
 *              Handles account search and retrieval operations.
 *
 * @author Sumee
 * @since 2026-01-28
 */
public with sharing class RI_QuickCreateController {
    private static final Integer SEARCH_PAGE_SIZE = 10;
    private static final Integer MIN_SEARCH_LENGTH = 3;

    private static final Set<String> ELIGIBLE_RECORD_TYPES = new Set<String>{
        'Individual_Account_Customer',
        'Individual_Account_Suspect_Prospect',
        'Business_Account_Customer',
        'Business_Account_Suspect_Prospect'
    };

    /**
     * @description Searches for accounts matching the search term.
     *              Also searches related contacts (first name, last name, email, phone)
     * @param searchTerm The search term to search for
     * @param offset The offset for pagination (reserved for future use)
     * @return List of AccountWrapper records
     */
    @AuraEnabled(cacheable=true)
    public static List<AccountWrapper> searchAccounts(String searchTerm, Integer offset) {
        if (!isValidSearchTerm(searchTerm)) {
            return new List<AccountWrapper>();
        }

        try {
            Set<Id> matchingAccountIds = findMatchingAccountIds(searchTerm.trim());

            if (matchingAccountIds.isEmpty()) {
                return new List<AccountWrapper>();
            }

            return queryAndTransformAccounts(matchingAccountIds, offset != null ? offset : 0);
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error searching accounts: ' + e.getMessage());
            return new List<AccountWrapper>();
        }
    }

    /**
     * @description Gets an account by ID
     * @param accountId The ID of the account to retrieve
     * @return The AccountWrapper record or null if not found
     */
    @AuraEnabled(cacheable=true)
    public static AccountWrapper getAccountById(String accountId) {
        if (String.isBlank(accountId)) {
            return null;
        }

        try {
            List<Account> accounts = [
                SELECT
                    Id,
                    Name,
                    RecordType.DeveloperName,
                    Phone,
                    VRNA__Email__c,
                    BillingStreet,
                    BillingCity,
                    BillingState,
                    BillingStateCode,
                    BillingPostalCode
                FROM Account
                WHERE Id = :accountId
                WITH USER_MODE
                LIMIT 1
            ];

            return accounts.isEmpty() ? null : createAccountWrapper(accounts[0]);
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error retrieving account: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Validates if the search term is valid
     * @param searchTerm The search term to validate
     * @return True if the search term is valid, false otherwise
     */

    private static Boolean isValidSearchTerm(String searchTerm) {
        return String.isNotBlank(searchTerm) && searchTerm.length() >= MIN_SEARCH_LENGTH;
    }

    private static Set<Id> findMatchingAccountIds(String searchTerm) {
        Set<Id> matchingIds = new Set<Id>();
        String sanitizedTerm = String.escapeSingleQuotes(searchTerm);

        // Search 1: Name fields (Account.Name, Contact.FirstName, Contact.LastName)
        searchInNameFields(sanitizedTerm, matchingIds);

        // Search 2: Email fields (Contact.Email)
        searchInEmailFields(sanitizedTerm, matchingIds);

        // Search 3: Phone fields (Contact.Phone, Contact.MobilePhone)
        searchInPhoneFields(sanitizedTerm, matchingIds);

        return matchingIds;
    }

    private static void searchInNameFields(String sanitizedTerm, Set<Id> matchingIds) {
        String searchQuery =
            'FIND \'' +
            sanitizedTerm +
            '*\' IN NAME FIELDS ' +
            'RETURNING ' +
            'Account(Id WHERE RecordType.DeveloperName IN (\'' +
            String.join(ELIGIBLE_RECORD_TYPES, '\',\'') +
            '\')), ' +
            'Contact(AccountId WHERE AccountId != null)';

        List<List<SObject>> searchResults = Search.query(searchQuery);
        collectAccountIds(searchResults, matchingIds);
        collectContactAccountIds(searchResults, matchingIds);
    }

    private static void searchInEmailFields(String sanitizedTerm, Set<Id> matchingIds) {
        String searchQuery =
            'FIND \'' +
            sanitizedTerm +
            '*\' IN EMAIL FIELDS ' +
            'RETURNING Contact(AccountId WHERE AccountId != null)';

        List<List<SObject>> searchResults = Search.query(searchQuery);

        if (!searchResults.isEmpty() && searchResults[0] != null) {
            for (SObject sobj : searchResults[0]) {
                Contact con = (Contact) sobj;
                if (con.AccountId != null) {
                    matchingIds.add(con.AccountId);
                }
            }
        }
    }

    private static void searchInPhoneFields(String sanitizedTerm, Set<Id> matchingIds) {
        // normalize the phone digits
        String normalizedPhone = RI_PhoneUtility.stripFormatting(sanitizedTerm);

        // only search if we have enough digits
        if (String.isBlank(normalizedPhone) || normalizedPhone.length() < 3) {
            return;
        }

        String searchQuery =
            'FIND \'' +
            normalizedPhone +
            '*\' IN PHONE FIELDS ' +
            'RETURNING Contact(AccountId WHERE AccountId != null)';

        List<List<SObject>> searchResults = Search.query(searchQuery);

        if (!searchResults.isEmpty() && searchResults[0] != null) {
            for (SObject sobj : searchResults[0]) {
                Contact con = (Contact) sobj;
                if (con.AccountId != null) {
                    matchingIds.add(con.AccountId);
                }
            }
        }
    }

    private static void collectAccountIds(List<List<SObject>> searchResults, Set<Id> matchingIds) {
        if (searchResults.isEmpty() || searchResults[0] == null) {
            return;
        }
        for (SObject sobj : searchResults[0]) {
            matchingIds.add(sobj.Id);
        }
    }

    private static void collectContactAccountIds(List<List<SObject>> searchResults, Set<Id> matchingIds) {
        if (searchResults.size() <= 1 || searchResults[1] == null) {
            return;
        }
        for (SObject sobj : searchResults[1]) {
            Contact con = (Contact) sobj;
            if (con.AccountId != null) {
                matchingIds.add(con.AccountId);
            }
        }
    }

    /**
     * @description Queries and transforms the accounts
     * @param matchingAccountIds The set of account IDs to query
     * @return The list of AccountWrapper records
     */
    private static List<AccountWrapper> queryAndTransformAccounts(Set<Id> matchingAccountIds, Integer offset) {
        List<AccountWrapper> results = new List<AccountWrapper>();

        // Use static SOQL with bind variables
        List<Account> accounts = [
            SELECT
                Id,
                Name,
                RecordType.DeveloperName,
                Phone,
                VRNA__Email__c,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingStateCode,
                BillingPostalCode
            FROM Account
            WHERE Id IN :matchingAccountIds AND RecordType.DeveloperName IN :ELIGIBLE_RECORD_TYPES
            WITH USER_MODE
            ORDER BY Name ASC
            LIMIT :SEARCH_PAGE_SIZE
            OFFSET :offset
        ];

        for (Account acc : accounts) {
            results.add(createAccountWrapper(acc));
        }

        return results;
    }

    /**
     * @description Creates an AccountWrapper record for the given Account
     * @param acc The Account record to create the wrapper from
     * @return The AccountWrapper record with the account information
     */

    private static AccountWrapper createAccountWrapper(Account acc) {
        AccountWrapper wrapper = new AccountWrapper();
        wrapper.id = acc.Id;
        wrapper.name = acc.Name;
        wrapper.phone = acc.Phone;
        wrapper.email = acc.VRNA__Email__c;
        wrapper.formattedAddress = buildFormattedAddress(acc);

        setAccountTypeInfo(wrapper, acc);

        return wrapper;
    }

    /**
     * @description Sets the account type information for the given Account
     * @param wrapper The AccountWrapper record to set the account type information to
     * @param acc The Account record to get the account type information from
     */
    private static void setAccountTypeInfo(AccountWrapper wrapper, Account acc) {
        String recordTypeName = acc.RecordType != null ? acc.RecordType.DeveloperName : null;

        if (String.isBlank(recordTypeName)) {
            wrapper.isPersonal = false;
            wrapper.isCommercial = false;
            return;
        }

        String rtLower = recordTypeName.toLowerCase();

        if (rtLower.contains('individual') || rtLower.contains('personal')) {
            wrapper.accountType = 'Personal';
            wrapper.isPersonal = true;
            wrapper.isCommercial = false;
        } else if (rtLower.contains('business') || rtLower.contains('commercial')) {
            wrapper.accountType = 'Business';
            wrapper.isPersonal = false;
            wrapper.isCommercial = true;
        }
    }

    private static String buildFormattedAddress(Account acc) {
        List<String> parts = new List<String>();

        if (String.isNotBlank(acc.BillingStreet)) {
            parts.add(acc.BillingStreet.split('\n')[0].trim());
        }

        String cityStateZip = buildCityStateZip(acc);
        if (String.isNotBlank(cityStateZip)) {
            parts.add(cityStateZip);
        }

        return String.join(parts, ', ');
    }

    private static String buildCityStateZip(Account acc) {
        List<String> components = new List<String>();

        if (String.isNotBlank(acc.BillingCity)) {
            components.add(acc.BillingCity);
        }
        if (String.isNotBlank(acc.BillingStateCode)) {
            components.add(acc.BillingStateCode);
        } else if (String.isNotBlank(acc.BillingState)) {
            components.add(acc.BillingState);
        }
        if (String.isNotBlank(acc.BillingPostalCode)) {
            components.add(acc.BillingPostalCode);
        }

        return String.join(components, ', ');
    }

    /**
     * @description Wrapper class for Account data displayed in the UI
     */
    public class AccountWrapper {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String accountType;
        @AuraEnabled
        public Boolean isPersonal;
        @AuraEnabled
        public Boolean isCommercial;
        @AuraEnabled
        public String formattedAddress;
        @AuraEnabled
        public String phone;
        @AuraEnabled
        public String email;
    }
}
