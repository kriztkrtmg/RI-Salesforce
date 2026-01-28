/**
 * @description Controller for Quick Create Account Form LWC component.
 *              Handles account creation, field lookups, and validation.
 *
 * @author Renegade Insurance
 * @since 2026-01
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
        List<UserWrapper> results = new List<UserWrapper>();

        if (String.isBlank(searchTerm) || searchTerm.length() < MIN_SEARCH_LENGTH) {
            return results;
        }

        try {
            String likePattern = '%' + String.escapeSingleQuotes(searchTerm.trim()) + '%';

            for (User u : [
                SELECT Id, Name, Email
                FROM User
                WHERE IsActive = TRUE AND (Name LIKE :likePattern OR Email LIKE :likePattern)
                WITH USER_MODE
                ORDER BY Name
                LIMIT :SEARCH_LIMIT
            ]) {
                results.add(new UserWrapper(u.Id, u.Name, u.Email));
            }
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error searching users: ' + e.getMessage());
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
            String sanitizedEmail = email.trim().toLowerCase();

            List<Account> accounts = [
                SELECT Id, Name
                FROM Account
                WHERE VRNA__Email__c = :sanitizedEmail
                WITH USER_MODE
                LIMIT 1
            ];

            if (!accounts.isEmpty()) {
                result.isValid = false;
                result.messages.add(
                    'Duplicate email found. Please use a different email or select the existing account.'
                );
                result.duplicateAccountId = accounts[0].Id;
                result.duplicateAccountName = accounts[0].Name;
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error validating email: ' + e.getMessage());
        }

        return result;
    }

    /**
     * @description Creates a new Account record
     * @param accountData Map containing account field values
     * @param accountType The account type (Personal/Commercial)
     * @return CreatedAccountResult with the new account details
     */
    @AuraEnabled
    public static CreatedAccountResult createAccount(Map<String, Object> accountData, String accountType) {
        if (accountData == null || accountData.isEmpty()) {
            RI_ExceptionUtils.throwAuraHandledException('Account data is required');
        }

        try {
            Account newAccount = new Account();
            newAccount.RecordTypeId = getRecordTypeId(accountType);

            // Set name from firstName/lastName or name field
            if (accountData.containsKey('firstName') && accountData.containsKey('lastName')) {
                newAccount.Name = accountData.get('firstName') + ' ' + accountData.get('lastName');
            } else if (accountData.containsKey('name')) {
                newAccount.Name = String.valueOf(accountData.get('name'));
            }

            // Basic fields
            setFieldIfPresent(newAccount, 'Phone', accountData, 'phone');
            setFieldIfPresent(newAccount, 'VRNA__Email__c', accountData, 'email');
            setFieldIfPresent(newAccount, 'VRNA__Referral_Source__c', accountData, 'source');

            if (accountType == 'Commercial') {
                setFieldIfPresent(newAccount, 'Industry', accountData, 'industry');
            }

            if (accountData.containsKey('assignedTo')) {
                newAccount.OwnerId = Id.valueOf(String.valueOf(accountData.get('assignedTo')));
            }

            // Address fields
            setFieldIfPresent(newAccount, 'BillingStreet', accountData, 'street');
            setFieldIfPresent(newAccount, 'BillingCity', accountData, 'city');
            setFieldIfPresent(newAccount, 'BillingState', accountData, 'state');
            setFieldIfPresent(newAccount, 'BillingPostalCode', accountData, 'postalCode');

            // Copy billing to shipping if requested
            if (accountData.containsKey('copyAddress') && Boolean.valueOf(accountData.get('copyAddress'))) {
                newAccount.ShippingStreet = newAccount.BillingStreet;
                newAccount.ShippingCity = newAccount.BillingCity;
                newAccount.ShippingState = newAccount.BillingState;
                newAccount.ShippingPostalCode = newAccount.BillingPostalCode;
            }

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

    private static void setFieldIfPresent(Account acc, String fieldName, Map<String, Object> data, String key) {
        if (data.containsKey(key) && data.get(key) != null) {
            acc.put(fieldName, String.valueOf(data.get(key)));
        }
    }

    /**
     * @description Wrapper class for picklist options
     */
    public class PicklistOption {
        @AuraEnabled
        public String label { get; private set; }

        @AuraEnabled
        public String value { get; private set; }

        @SuppressWarnings('PMD.EmptyStatementBlock')
        public PicklistOption() {
        }

        public PicklistOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    /**
     * @description Wrapper class for user search results
     */
    public class UserWrapper {
        @AuraEnabled
        public String id { get; private set; }

        @AuraEnabled
        public String name { get; private set; }

        @AuraEnabled
        public String email { get; private set; }

        @SuppressWarnings('PMD.EmptyStatementBlock')
        public UserWrapper() {
        }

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
        @AuraEnabled
        public Boolean isValid { get; set; }

        @AuraEnabled
        public List<String> messages { get; set; }

        @AuraEnabled
        public String duplicateAccountId { get; set; }

        @AuraEnabled
        public String duplicateAccountName { get; set; }

        public ValidationResult() {
            this.isValid = true;
            this.messages = new List<String>();
        }
    }

    /**
     * @description Wrapper class for created account results
     */
    public class CreatedAccountResult {
        @AuraEnabled
        public String accountId { get; private set; }

        @AuraEnabled
        public String accountName { get; private set; }

        @SuppressWarnings('PMD.EmptyStatementBlock')
        public CreatedAccountResult() {
        }

        public CreatedAccountResult(Id accountId, String accountName) {
            this.accountId = accountId;
            this.accountName = accountName;
        }
    }
}
