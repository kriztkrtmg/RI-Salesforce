/**
 * @description Controller class for Quick Create LWC component.
 *              Handles account search and retrieval operations.
 *
 * @author Renegade Insurance
 * @since 2026-01
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_QuickCreateController {
    private static final Integer SEARCH_PAGE_SIZE = 10;
    private static final Integer MIN_SEARCH_LENGTH = 2;

    private static final Set<String> ELIGIBLE_RECORD_TYPES = new Set<String>{
        'Individual_Account_Customer',
        'Individual_Account_Suspect_Prospect',
        'Business_Account_Customer',
        'Business_Account_Suspect_Prospect'
    };

    private static final List<String> ACCOUNT_FIELDS = new List<String>{
        'Id',
        'Name',
        'RecordType.DeveloperName',
        'Phone',
        'VRNA__Email__c',
        'BillingStreet',
        'BillingCity',
        'BillingState',
        'BillingStateCode',
        'BillingPostalCode'
    };

    private static final String ACCOUNT_FIELDS_STRING = String.join(ACCOUNT_FIELDS, ', ');
    private static final String RECORD_TYPE_FILTER = buildRecordTypeFilter();

    private static String buildRecordTypeFilter() {
        List<String> quotedTypes = new List<String>();
        for (String rt : ELIGIBLE_RECORD_TYPES) {
            quotedTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
        }
        return 'RecordType.DeveloperName IN (' + String.join(quotedTypes, ', ') + ')';
    }

    private static AccountWrapper transformAccount(Account acc) {
        String recordTypeName = acc.RecordType != null ? acc.RecordType.DeveloperName : null;
        String accountType = null;
        Boolean isPersonal = false;
        Boolean isCommercial = false;

        if (String.isNotBlank(recordTypeName)) {
            String rtLower = recordTypeName.toLowerCase();
            if (rtLower.contains('individual') || rtLower.contains('personal')) {
                accountType = 'Personal';
                isPersonal = true;
            } else if (rtLower.contains('business') || rtLower.contains('commercial')) {
                accountType = 'Commercial';
                isCommercial = true;
            }
        }

        return new AccountWrapper(
            acc.Id,
            acc.Name,
            accountType,
            isPersonal,
            isCommercial,
            buildFormattedAddress(acc),
            acc.Phone,
            acc.VRNA__Email__c
        );
    }

    private static String buildFormattedAddress(Account acc) {
        List<String> parts = new List<String>();

        if (String.isNotBlank(acc.BillingStreet)) {
            parts.add(acc.BillingStreet.split('\n')[0].trim());
        }

        List<String> cityStateZip = new List<String>();
        if (String.isNotBlank(acc.BillingCity)) {
            cityStateZip.add(acc.BillingCity);
        }
        if (String.isNotBlank(acc.BillingStateCode)) {
            cityStateZip.add(acc.BillingStateCode);
        } else if (String.isNotBlank(acc.BillingState)) {
            cityStateZip.add(acc.BillingState);
        }
        if (String.isNotBlank(acc.BillingPostalCode)) {
            cityStateZip.add(acc.BillingPostalCode);
        }

        if (!cityStateZip.isEmpty()) {
            parts.add(String.join(cityStateZip, ', '));
        }

        return String.join(parts, ', ');
    }

    /**
     * @description Searches for accounts matching the search term
     * @param searchTerm The search term to search for
     * @param offset The offset to start searching from
     * @return List of AccountWrapper records
     */
    @AuraEnabled(cacheable=true)
    public static List<AccountWrapper> searchAccounts(String searchTerm, Integer offset) {
        List<AccountWrapper> results = new List<AccountWrapper>();

        if (String.isBlank(searchTerm) || searchTerm.length() < MIN_SEARCH_LENGTH) {
            return results;
        }

        try {
            String sanitizedTerm = String.escapeSingleQuotes(searchTerm.trim());
            String likePattern = '%' + sanitizedTerm + '%';
            Integer validOffset = (offset != null && offset >= 0) ? offset : 0;

            String query =
                'SELECT ' +
                ACCOUNT_FIELDS_STRING +
                ' FROM Account' +
                ' WHERE Name LIKE \'' +
                likePattern +
                '\'' +
                ' AND ' +
                RECORD_TYPE_FILTER +
                ' WITH USER_MODE' +
                ' ORDER BY Name ASC' +
                ' LIMIT ' +
                SEARCH_PAGE_SIZE +
                ' OFFSET ' +
                validOffset;

            for (Account acc : Database.query(query)) {
                results.add(transformAccount(acc));
            }
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error searching accounts: ' + e.getMessage());
        }

        return results;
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

            return accounts.isEmpty() ? null : transformAccount(accounts[0]);
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error retrieving account: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Wrapper class for Account data displayed in the UI
     */
    public class AccountWrapper {
        /** @description The account ID */
        @AuraEnabled
        public String id { get; private set; }

        /** @description The account name */
        @AuraEnabled
        public String name { get; private set; }

        /** @description The account type (Personal/Commercial) */
        @AuraEnabled
        public String accountType { get; private set; }

        /** @description Whether the account is personal */
        @AuraEnabled
        public Boolean isPersonal { get; private set; }

        /** @description Whether the account is commercial */
        @AuraEnabled
        public Boolean isCommercial { get; private set; }

        /** @description The formatted billing address */
        @AuraEnabled
        public String formattedAddress { get; private set; }

        /** @description The phone number */
        @AuraEnabled
        public String phone { get; private set; }

        /** @description The email address */
        @AuraEnabled
        public String email { get; private set; }

        /**
         * @description Constructor for AccountWrapper
         * @param id Account ID
         * @param name Account name
         * @param accountType Account type (Personal/Commercial)
         * @param isPersonal Whether account is personal
         * @param isCommercial Whether account is commercial
         * @param formattedAddress Formatted billing address
         * @param phone Phone number
         * @param email Email address
         */
        @SuppressWarnings('PMD.ExcessiveParameterList, PMD.AvoidBooleanMethodParameters')
        public AccountWrapper(
            String id,
            String name,
            String accountType,
            Boolean isPersonal,
            Boolean isCommercial,
            String formattedAddress,
            String phone,
            String email
        ) {
            this.id = id;
            this.name = name;
            this.accountType = accountType;
            this.isPersonal = isPersonal;
            this.isCommercial = isCommercial;
            this.formattedAddress = formattedAddress;
            this.phone = phone;
            this.email = email;
        }
    }
}
