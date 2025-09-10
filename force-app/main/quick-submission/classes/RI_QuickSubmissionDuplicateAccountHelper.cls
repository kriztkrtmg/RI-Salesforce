/**
 * @description Helper class for duplicate account checking logic
 * @author Salesforce Developer
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ApexSOQLInjection')
public without sharing class RI_QuickSubmissionDuplicateAccountHelper {
    /**
     * @description Validates input parameters for duplicate account check
     * @param firstName - First name to check
     * @param lastName - Last name to check
     * @param companyName - Company name to check
     * @param email - Email to check
     * @param phone - Phone to check
     * @param department - Department (Personal/Commercial)
     * @return Boolean indicating if validation passed
     */
    public static Boolean validateInputs(
        String firstName,
        String lastName,
        String companyName,
        String email,
        String phone,
        String department
    ) {
        if (department == 'Personal') {
            return validatePersonalInputs(firstName, lastName, email, phone);
        } else if (department == 'Commercial') {
            return validateCommercialInputs(companyName, email, phone);
        }
        return false;
    }

    /**
     * @description Validates inputs for personal accounts
     * @param firstName - First name to validate
     * @param lastName - Last name to validate
     * @param email - Email to validate
     * @param phone - Phone to validate
     * @return Boolean indicating if validation passed
     */
    private static Boolean validatePersonalInputs(String firstName, String lastName, String email, String phone) {
        return String.isNotBlank(firstName) &&
            String.isNotBlank(lastName) &&
            (String.isNotBlank(email) || String.isNotBlank(phone));
    }

    /**
     * @description Validates inputs for commercial accounts
     * @param companyName - Company name to validate
     * @param email - Email to validate
     * @param phone - Phone to validate
     * @return Boolean indicating if validation passed
     */
    private static Boolean validateCommercialInputs(String companyName, String email, String phone) {
        return String.isNotBlank(companyName) && (String.isNotBlank(email) || String.isNotBlank(phone));
    }

    /**
     * @description Builds the base SOQL query for duplicate account checking
     * @param department - Department (Personal/Commercial)
     * @return String containing the base query
     */
    public static String buildBaseQuery(String department) {
        String baseFields =
            'SELECT Id, Name, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone, VRNA__Cell_Phone__c, ' +
            'RecordType.Name, RecordType.DeveloperName, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, ' +
            'VRNA__Account_Manager__r.Name, VRNA__Primary_Producer__r.Name, ' +
            'VRNA__Referral_Source__c, Partner__c, Customer_Name__c, ' +
            'Normalized_Phone__c, ' +
            'ShippingStreet, ShippingCity, ShippingState, ShippingPostalCode, ShippingCountry, ShippingStateCode, ' +
            'VRNA__D_B_A__c, VRNA__Date_Business_Started__c, Business_NAICS_Code__r.NAICS_Code__c, Business_NAICS_Code__r.NAICS_Description__c, Business_NAICS_Code__r.Industry_Title__c ' +
            'FROM Account ';

        if (department == 'Personal') {
            return baseFields +
                'WHERE VRNA__First_Name__c != null ' +
                'AND VRNA__Last_Name__c != null ' +
                'AND (VRNA__Email__c != null OR Normalized_Phone__c != null) ' +
                'AND RecordType.DeveloperName != null ' +
                'AND (';
        } else {
            return baseFields +
                'WHERE Name != null ' +
                'AND (VRNA__Email__c != null OR Normalized_Phone__c != null) ' +
                'AND RecordType.DeveloperName != null ' +
                'AND (';
        }
    }

    /**
     * @description Builds the name matching criteria for the query
     * @param firstName - First name for personal accounts
     * @param lastName - Last name for personal accounts
     * @param companyName - Company name for commercial accounts
     * @param department - Department (Personal/Commercial)
     * @return String containing the name matching criteria
     */
    public static String buildNameMatchingCriteria(
        String firstName,
        String lastName,
        String companyName,
        String department
    ) {
        if (department == 'Personal') {
            return buildPersonalNameMatching(firstName, lastName);
        } else {
            return buildCommercialNameMatching(companyName);
        }
    }

    /**
     * @description Builds name matching criteria for personal accounts
     * @param firstName - First name to match against
     * @param lastName - Last name to match against
     * @return String containing personal name matching criteria
     */
    private static String buildPersonalNameMatching(String firstName, String lastName) {
        String firstNameCriteria = buildFuzzyMatchingCriteria('VRNA__First_Name__c', firstName);
        String lastNameCriteria = buildFuzzyMatchingCriteria('VRNA__Last_Name__c', lastName);

        return firstNameCriteria + ') AND (' + lastNameCriteria + ') AND (';
    }

    /**
     * @description Builds name matching criteria for commercial accounts
     * @param companyName - Company name to match against
     * @return String containing commercial name matching criteria
     */
    private static String buildCommercialNameMatching(String companyName) {
        return buildFuzzyMatchingCriteria('Name', companyName) + ') AND (';
    }

    /**
     * @description Builds fuzzy matching criteria for a field
     * @param fieldName - Name of the field to match
     * @param value - Value to match against
     * @return String containing fuzzy matching criteria
     */
    private static String buildFuzzyMatchingCriteria(String fieldName, String value) {
        if (String.isBlank(value)) {
            return '';
        }

        String escapedValue = String.escapeSingleQuotes(value.trim());
        return fieldName +
            ' LIKE \'%' +
            escapedValue +
            '%\' OR ' +
            fieldName +
            ' LIKE \'%' +
            escapedValue.toLowerCase() +
            '%\' OR ' +
            fieldName +
            ' LIKE \'%' +
            escapedValue.toUpperCase() +
            '%\'';
    }

    /**
     * @description Builds the contact matching criteria (email/phone)
     * @param email - Email to match
     * @param phone - Phone to match
     * @return String containing contact matching criteria
     */
    public static String buildContactMatchingCriteria(String email, String phone) {
        List<String> criteria = new List<String>();

        if (String.isNotBlank(email)) {
            criteria.add('VRNA__Email__c = \'' + String.escapeSingleQuotes(email.trim()) + '\'');
        }

        if (String.isNotBlank(phone)) {
            criteria.add('Normalized_Phone__c = \'' + String.escapeSingleQuotes(phone.trim()) + '\'');
        }

        return String.join(criteria, ' OR ');
    }

    /**
     * @description Builds the record type filter for the query
     * @param department - Department (Personal/Commercial)
     * @return String containing record type filter
     */
    public static String buildRecordTypeFilter(String department) {
        String recordTypePattern = department == 'Personal' ? 'Individual' : 'Business';
        return ') AND RecordType.DeveloperName LIKE \'%' +
            recordTypePattern +
            '%\' ' +
            'ORDER BY CreatedDate DESC LIMIT 1';
    }

    /**
     * @description Executes the duplicate account query
     * @param query - Complete SOQL query to execute
     * @return List of Account records
     */
    public static List<Account> executeDuplicateQuery(String query) {
        try {
            return Database.query(query);
        } catch (Exception e) {
            Logger.debug('Error executing duplicate account query: ' + e.getMessage());
            throw new AuraHandledException('Error executing duplicate account query: ' + e.getMessage());
        }
    }

    /**
     * @description Creates the duplicate account result
     * @param accounts - List of duplicate accounts found
     * @return DuplicateAccountResult object
     */
    public static RI_QuickSubmissionService.DuplicateAccountResult createDuplicateResult(List<Account> accounts) {
        if (accounts.isEmpty()) {
            return new RI_QuickSubmissionService.DuplicateAccountResult(false, null, null);
        }

        Account duplicateAccount = accounts[0];
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesByAccountId(duplicateAccount.Id);

        return new RI_QuickSubmissionService.DuplicateAccountResult(true, duplicateAccount, policies);
    }

    /**
     * @description Checks for duplicate accounts based on department-specific criteria
     * @param firstName - First name to check (for Personal accounts)
     * @param lastName - Last name to check (for Personal accounts)
     * @param companyName - Company name to check (for Commercial accounts)
     * @param email - Email to check
     * @param phone - Phone to check
     * @param department - Department (Personal/Commercial) to determine record type
     * @return DuplicateAccountResult containing duplicate account details if found
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static RI_QuickSubmissionService.DuplicateAccountResult checkDuplicateAccount(
        String firstName,
        String lastName,
        String companyName,
        String email,
        String phone,
        String department
    ) {
        try {
            // Validate inputs using helper class
            if (!validateInputs(firstName, lastName, companyName, email, phone, department)) {
                return new RI_QuickSubmissionService.DuplicateAccountResult(false, null, null);
            }

            // Build query using helper class
            String query = buildBaseQuery(department);
            query += buildNameMatchingCriteria(firstName, lastName, companyName, department);
            query += buildContactMatchingCriteria(email, phone);
            query += buildRecordTypeFilter(department);

            // Execute query and create result using helper class
            List<Account> duplicateAccounts = executeDuplicateQuery(query);
            return createDuplicateResult(duplicateAccounts);
        } catch (Exception e) {
            Logger.debug('Error in checkDuplicateAccount: ' + e.getMessage());
            throw new AuraHandledException('Error checking for duplicate accounts: ' + e.getMessage());
        }
    }
}
