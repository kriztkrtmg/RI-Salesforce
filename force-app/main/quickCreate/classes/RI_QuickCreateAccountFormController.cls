/**
 * @description Controller for Quick Create Account Form LWC component.
 *              Handles account creation, field lookups, and validation.
 *
 * @author Sumee
 * @since 2026-01-28
 */
public with sharing class RI_QuickCreateAccountFormController {
    private static final Integer MIN_SEARCH_LENGTH = 2;
    private static final Integer SEARCH_LIMIT = 10;

    /**
     * @description Gets picklist values for Source field
     * @return List of PicklistOption records
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getSourceOptions() {
        return getPicklistOptions(Account.VRNA__Referral_Source__c, 'source');
    }

    /**
     * @description Gets picklist values for Industry field
     * @return List of PicklistOption records
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getIndustryOptions() {
        return getPicklistOptions(Account.Industry, 'industry');
    }

    private static List<PicklistOption> getPicklistOptions(Schema.SObjectField field, String fieldName) {
        List<PicklistOption> options = new List<PicklistOption>();

        try {
            for (Schema.PicklistEntry entry : field.getDescribe().getPicklistValues()) {
                if (entry.isActive()) {
                    options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
                }
            }
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error loading ' + fieldName + ' options: ' + e.getMessage());
        }

        return options;
    }

    /**
     * @description Searches for active users
     * @param searchTerm The search term to filter users
     * @return List of UserWrapper records
     */
    @AuraEnabled(cacheable=true)
    public static List<UserWrapper> searchUsers(String searchTerm) {
        if (String.isBlank(searchTerm) || searchTerm.length() < MIN_SEARCH_LENGTH) {
            return new List<UserWrapper>();
        }

        try {
            return executeUserSearch(searchTerm.trim());
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error searching users: ' + e.getMessage());
            return new List<UserWrapper>();
        }
    }

    private static List<UserWrapper> executeUserSearch(String searchTerm) {
        List<UserWrapper> results = new List<UserWrapper>();
        String sanitizedTerm = String.escapeSingleQuotes(searchTerm);

        String searchQuery =
            'FIND \'' +
            sanitizedTerm +
            '*\' IN ALL FIELDS ' +
            'RETURNING User(Id, Name, Email WHERE IsActive = TRUE LIMIT ' +
            SEARCH_LIMIT +
            ')';

        List<List<SObject>> searchResults = Search.query(searchQuery);

        if (!searchResults.isEmpty() && searchResults[0] != null) {
            for (SObject sobj : searchResults[0]) {
                User u = (User) sobj;
                results.add(new UserWrapper(u.Id, u.Name, u.Email));
            }
        }

        return results;
    }

    /**
     * @description Validates if email already exists on another account
     * @param email The email address to validate
     * @return ValidationResult with duplicate information if found
     */
    @AuraEnabled(cacheable=true)
    public static ValidationResult validateEmail(String email) {
        ValidationResult result = new ValidationResult();

        if (String.isBlank(email)) {
            return result;
        }

        try {
            checkForDuplicateEmail(email.trim().toLowerCase(), result);
        } catch (Exception e) {
            // validation is non blocking, return valid result
            result.isValid = true;
        }

        return result;
    }

    private static void checkForDuplicateEmail(String sanitizedEmail, ValidationResult result) {
        List<Account> accounts = [
            SELECT Id, Name
            FROM Account
            WHERE VRNA__Email__c = :sanitizedEmail
            WITH USER_MODE
            LIMIT 1
        ];

        if (!accounts.isEmpty()) {
            result.isValid = false;
            result.messages.add('Duplicate email found. Please use a different email or select the existing account.');
            result.duplicateAccountId = accounts[0].Id;
            result.duplicateAccountName = accounts[0].Name;
        }
    }

    /**
     * @description Creates a new Account record
     * @param accountData Map containing account field values
     * @param accountType The account type (Personal/Commercial)
     * @return CreatedAccountResult with the new account details
     */
    @AuraEnabled
    public static CreatedAccountResult createAccount(Map<String, Object> accountData, String accountType) {
        validateAccountData(accountData);

        try {
            Account newAccount = buildAccount(accountData, accountType);
            insert as user newAccount;
            return new CreatedAccountResult(newAccount.Id, newAccount.Name);
        } catch (DmlException e) {
            RI_ExceptionUtils.throwAuraHandledException(RI_ExceptionUtils.extractUserFriendlyMessage(e));
            return null;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating account: ' + e.getMessage());
            return null;
        }
    }

    private static void validateAccountData(Map<String, Object> accountData) {
        if (accountData == null || accountData.isEmpty()) {
            RI_ExceptionUtils.throwAuraHandledException('Account data is required');
        }
    }

    private static Account buildAccount(Map<String, Object> accountData, String accountType) {
        Account newAccount = new Account();
        newAccount.RecordTypeId = getRecordTypeId(accountType);

        setAccountName(newAccount, accountData);
        setBasicFields(newAccount, accountData, accountType);
        setAddressFields(newAccount, accountData);

        return newAccount;
    }

    private static void setAccountName(Account acc, Map<String, Object> data) {
        if (data.containsKey('firstName') && data.containsKey('lastName')) {
            acc.Name = data.get('firstName') + ' ' + data.get('lastName');
        } else if (data.containsKey('name')) {
            acc.Name = String.valueOf(data.get('name'));
        }
    }

    /**
     * @description Wrapper class for field mapping
     * @param fieldName The field name to set
     * @param dataKey The data key to get the value from
     */
    private class FieldMapping {
        public String fieldName;
        public String dataKey;

        /**
         * @description Creates a new field mapping
         * @param fieldName The Account field API name
         * @param dataKey The key in the data map
         */
        public FieldMapping(String fieldName, String dataKey) {
            this.fieldName = fieldName;
            this.dataKey = dataKey;
        }
    }

    /**
     * @description Sets the basic fields for the account
     * @param acc The account to set the basic fields for
     * @param data The data to get the values from
     * @param accountType The account type (Personal/Commercial)
     */
    private static void setBasicFields(Account acc, Map<String, Object> data, String accountType) {
        List<FieldMapping> mappings = new List<FieldMapping>{
            new FieldMapping('Phone', 'phone'),
            new FieldMapping('VRNA__Email__c', 'email'),
            new FieldMapping('VRNA__Referral_Source__c', 'source')
        };

        if (accountType == 'Commercial') {
            mappings.add(new FieldMapping('Industry', 'industry'));
        }

        applyFieldMappings(acc, data, mappings);

        if (data.containsKey('assignedTo')) {
            acc.OwnerId = Id.valueOf(String.valueOf(data.get('assignedTo')));
        }
    }

    private static void setAddressFields(Account acc, Map<String, Object> data) {
        List<FieldMapping> mappings = new List<FieldMapping>{
            new FieldMapping('BillingStreet', 'street'),
            new FieldMapping('BillingCity', 'city'),
            new FieldMapping('BillingState', 'state'),
            new FieldMapping('BillingPostalCode', 'postalCode')
        };

        applyFieldMappings(acc, data, mappings);
        copyBillingToShippingIfRequested(acc, data);
    }

    private static void applyFieldMappings(Account acc, Map<String, Object> data, List<FieldMapping> mappings) {
        for (FieldMapping mapping : mappings) {
            if (data.containsKey(mapping.dataKey) && data.get(mapping.dataKey) != null) {
                acc.put(mapping.fieldName, String.valueOf(data.get(mapping.dataKey)));
            }
        }
    }

    private static void copyBillingToShippingIfRequested(Account acc, Map<String, Object> data) {
        if (data.containsKey('copyAddress') && Boolean.valueOf(data.get('copyAddress'))) {
            acc.ShippingStreet = acc.BillingStreet;
            acc.ShippingCity = acc.BillingCity;
            acc.ShippingState = acc.BillingState;
            acc.ShippingPostalCode = acc.BillingPostalCode;
        }
    }

    private static Id getRecordTypeId(String accountType) {
        String recordTypeName = accountType == 'Commercial'
            ? 'Business_Account_Suspect_Prospect'
            : 'Individual_Account_Suspect_Prospect';

        try {
            return [
                SELECT Id
                FROM RecordType
                WHERE SObjectType = 'Account' AND DeveloperName = :recordTypeName
                WITH USER_MODE
                LIMIT 1
            ]
            .Id;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Record type not found: ' + recordTypeName);
            return null;
        }
    }

    /**
     * @description Wrapper class for picklist options
     */
    public class PicklistOption {
        /** @description The display label for the picklist option */
        @AuraEnabled
        public String label { get; private set; }

        /** @description The API value for the picklist option */
        @AuraEnabled
        public String value { get; private set; }

        /**
         * @description Default constructor for JSON deserialization
         */
        @SuppressWarnings('PMD.EmptyStatementBlock')
        public PicklistOption() {
        }

        /**
         * @description Creates a new picklist option
         * @param label The display label
         * @param value The API value
         */
        public PicklistOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    /**
     * @description Wrapper class for user search results
     */
    public class UserWrapper {
        /** @description The user's Salesforce ID */
        @AuraEnabled
        public String id { get; private set; }

        /** @description The user's full name */
        @AuraEnabled
        public String name { get; private set; }

        /** @description The user's email address */
        @AuraEnabled
        public String email { get; private set; }

        /**
         * @description Default constructor for JSON deserialization
         */
        @SuppressWarnings('PMD.EmptyStatementBlock')
        public UserWrapper() {
        }

        /**
         * @description Creates a new user wrapper
         * @param id The user ID
         * @param name The user name
         * @param email The user email
         */
        public UserWrapper(Id id, String name, String email) {
            this.id = id;
            this.name = name;
            this.email = email;
        }
    }

    /**
     * @description Wrapper class for validation results
     */
    public class ValidationResult {
        /** @description Whether the validation passed */
        @AuraEnabled
        public Boolean isValid { get; set; }

        /** @description List of validation messages */
        @AuraEnabled
        public List<String> messages { get; set; }

        /** @description ID of duplicate account if found */
        @AuraEnabled
        public String duplicateAccountId { get; set; }

        /** @description Name of duplicate account if found */
        @AuraEnabled
        public String duplicateAccountName { get; set; }

        /**
         * @description Creates a new validation result with default valid state
         */
        public ValidationResult() {
            this.isValid = true;
            this.messages = new List<String>();
        }
    }

    /**
     * @description Wrapper class for created account results
     */
    public class CreatedAccountResult {
        /** @description The created account's Salesforce ID */
        @AuraEnabled
        public String accountId { get; private set; }

        /** @description The created account's name */
        @AuraEnabled
        public String accountName { get; private set; }

        /**
         * @description Default constructor for JSON deserialization
         */
        @SuppressWarnings('PMD.EmptyStatementBlock')
        public CreatedAccountResult() {
        }

        /**
         * @description Creates a new result with account details
         * @param accountId The account ID
         * @param accountName The account name
         */
        public CreatedAccountResult(Id accountId, String accountName) {
            this.accountId = accountId;
            this.accountName = accountName;
        }
    }
}
