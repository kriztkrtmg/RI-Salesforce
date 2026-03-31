/**
 * Controller for creating Commercial Accounts with primary contacts in Quick Create flow.
 *
 * JIRA: VRNA-9784
 * Author: Renegade Engineering
 * Date: 2026-01-29
 *
 * @description Provides Apex methods for LWC to create Commercial Accounts with:
 *   - Business information capture (Lead Source, Partner Name, NAICS Code, etc.)
 *   - Primary contact creation
 *   - Duplicate detection by name, FEIN, and phone
 *   - Picklist options for lead source
 */
public with sharing class RI_CommercialAccountCreationController {
    // ============================================================================
    // Inner Classes
    // ============================================================================

    /**
     * Request wrapper for creating a commercial account
     */
    public class CommercialAccountRequest {
        // Lead Information
        @AuraEnabled
        public String leadSource { get; set; }
        @AuraEnabled
        public String partnerName { get; set; }

        // Business Information
        @AuraEnabled
        public String businessName { get; set; }
        @AuraEnabled
        public Date dateBusinessStarted { get; set; }
        @AuraEnabled
        public String businessPhone { get; set; }
        @AuraEnabled
        public String naicsCode { get; set; }
        @AuraEnabled
        public String naicsDescription { get; set; }
        @AuraEnabled
        public String sicCode { get; set; }
        @AuraEnabled
        public String nationalIndustryTitle { get; set; }
        @AuraEnabled
        public String fein { get; set; }

        // Address Information
        @AuraEnabled
        public String billingStreet { get; set; }
        @AuraEnabled
        public String billingCity { get; set; }
        @AuraEnabled
        public String billingState { get; set; }
        @AuraEnabled
        public String billingPostalCode { get; set; }
        @AuraEnabled
        public String billingCountry { get; set; }

        // Primary Contact Information
        @AuraEnabled
        public String contactFirstName { get; set; }
        @AuraEnabled
        public String contactLastName { get; set; }
        @AuraEnabled
        public String contactEmail { get; set; }
        @AuraEnabled
        public String contactPhone { get; set; }

        // Force save flag (bypass duplicate warning)
        @AuraEnabled
        public Boolean forceSave { get; set; }

        public CommercialAccountRequest() {
            this.billingCountry = 'US';
            this.forceSave = false;
        }
    }

    /**
     * Sanitized duplicate account summary — excludes sensitive fields like FEIN
     */
    public class DuplicateAccountSummary {
        @AuraEnabled
        public Id Id { get; set; }
        @AuraEnabled
        public String Name { get; set; }
        @AuraEnabled
        public String Phone { get; set; }
        @AuraEnabled
        public String BillingCity { get; set; }
        @AuraEnabled
        public String BillingState { get; set; }
        @AuraEnabled
        public String RecordTypeName { get; set; }

        public DuplicateAccountSummary(Account acc) {
            this.Id = acc.Id;
            this.Name = acc.Name;
            this.Phone = acc.Phone;
            this.BillingCity = acc.BillingCity;
            this.BillingState = acc.BillingState;
            this.RecordTypeName = acc.RecordType?.Name;
        }
    }

    /**
     * Result wrapper for commercial account creation
     */
    public class CommercialAccountResult {
        @AuraEnabled
        public Boolean success { get; set; }
        @AuraEnabled
        public Id accountId { get; set; }
        @AuraEnabled
        public Id contactId { get; set; }
        @AuraEnabled
        public String message { get; set; }
        @AuraEnabled
        public List<DuplicateAccountSummary> duplicates { get; set; }

        public CommercialAccountResult() {
            this.success = false;
            this.duplicates = new List<DuplicateAccountSummary>();
        }
    }

    /**
     * Picklist option wrapper for combobox components
     */
    public class PicklistOption {
        @AuraEnabled
        public String label { get; set; }
        @AuraEnabled
        public String value { get; set; }

        public PicklistOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    // ============================================================================
    // Public AuraEnabled Methods
    // ============================================================================

    /**
     * Creates a commercial account with primary contact
     * @param request CommercialAccountRequest containing all account and contact data
     * @return CommercialAccountResult with success status, IDs, or error info
     */
    @AuraEnabled
    public static CommercialAccountResult createCommercialAccount(CommercialAccountRequest request) {
        CommercialAccountResult result = new CommercialAccountResult();
        Savepoint sp = Database.setSavepoint();

        try {
            // Validate required fields
            validateRequest(request);

            // Check for duplicates (unless force save is enabled)
            if (!request.forceSave) {
                List<Account> duplicates = findPotentialDuplicates(request);
                if (!duplicates.isEmpty()) {
                    result.success = false;
                    result.message = 'Potential duplicate accounts found.';
                    for (Account acc : duplicates) {
                        result.duplicates.add(new DuplicateAccountSummary(acc));
                    }
                    return result;
                }
            }

            // Get or create NAICS code record if provided
            Id naicsLookupId = null;
            if (String.isNotBlank(request.naicsCode)) {
                naicsLookupId = getOrCreateNaicsCode(request);
            }

            // Create the Commercial Account
            Account newAccount = buildAccountFromRequest(request, naicsLookupId);
            insert newAccount;

            // Create the Primary Contact if contact info provided
            Contact newContact = null;
            if (hasContactInfo(request)) {
                newContact = buildContactFromRequest(request, newAccount.Id);
                insert newContact;
            }

            // Create account creation activity task
            createAccountCreationActivity(newAccount.Id, newContact?.Id);

            result.success = true;
            result.accountId = newAccount.Id;
            result.contactId = newContact?.Id;
            result.message = 'Commercial account created successfully.';
        } catch (AuraHandledException e) {
            Database.rollback(sp);
            throw e;
        } catch (Exception e) {
            Database.rollback(sp);
            throw new AuraHandledException('Error creating commercial account: ' + e.getMessage());
        }

        return result;
    }

    /**
     * Gets lead source picklist options from Account.Lead_Source__c field
     * @return List of PicklistOption for lead sources
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getLeadSourceOptions() {
        List<PicklistOption> options = new List<PicklistOption>();

        try {
            Schema.DescribeFieldResult fieldResult = Account.Lead_Source__c.getDescribe();
            List<Schema.PicklistEntry> entries = fieldResult.getPicklistValues();

            for (Schema.PicklistEntry entry : entries) {
                if (entry.isActive()) {
                    options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
                }
            }
        } catch (Exception e) {
            // If Lead_Source__c doesn't exist, return empty list
            // This prevents errors in orgs without this custom field
        }

        return options;
    }

    /**
     * Gets business type picklist options from Account.Type field
     * @return List of PicklistOption for business types
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getBusinessTypeOptions() {
        List<PicklistOption> options = new List<PicklistOption>();

        Schema.DescribeFieldResult fieldResult = Account.Type.getDescribe();
        List<Schema.PicklistEntry> entries = fieldResult.getPicklistValues();

        for (Schema.PicklistEntry entry : entries) {
            if (entry.isActive()) {
                options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
            }
        }

        return options;
    }

    /**
     * Gets industry picklist options from Account.Industry field
     * @return List of PicklistOption for industries
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getIndustryOptions() {
        List<PicklistOption> options = new List<PicklistOption>();

        Schema.DescribeFieldResult fieldResult = Account.Industry.getDescribe();
        List<Schema.PicklistEntry> entries = fieldResult.getPicklistValues();

        for (Schema.PicklistEntry entry : entries) {
            if (entry.isActive()) {
                options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
            }
        }

        return options;
    }

    /**
     * Gets US state options for address fields
     * @return List of PicklistOption for US states
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getStateOptions() {
        List<PicklistOption> options = new List<PicklistOption>();
        Map<String, String> states = RI_AddressUtility.getStateCodeToNameMap();

        List<String> sortedCodes = new List<String>(states.keySet());
        sortedCodes.sort();

        for (String code : sortedCodes) {
            options.add(new PicklistOption(states.get(code), code));
        }

        return options;
    }

    // ============================================================================
    // Private Helper Methods
    // ============================================================================

    /**
     * Validates required fields in the request
     * @param request The request to validate
     * @throws AuraHandledException if validation fails
     */
    private static void validateRequest(CommercialAccountRequest request) {
        List<String> errors = new List<String>();

        // Lead Source is required
        if (String.isBlank(request.leadSource)) {
            errors.add('Lead Source is required.');
        }

        // Partner Name is required
        if (String.isBlank(request.partnerName)) {
            errors.add('Partner Name is required.');
        }

        // Business name is required
        if (String.isBlank(request.businessName)) {
            errors.add('Business Name is required.');
        }

        // Date Business Started is required
        if (request.dateBusinessStarted == null) {
            errors.add('Date Business Started is required.');
        }

        // Business Phone is required
        if (String.isBlank(request.businessPhone)) {
            errors.add('Business Phone is required.');
        }

        // NAICS Code is required
        if (String.isBlank(request.naicsCode)) {
            errors.add('NAICS Code is required.');
        }

        // Address fields are required
        if (String.isBlank(request.billingStreet)) {
            errors.add('Street Address is required.');
        }
        if (String.isBlank(request.billingCity)) {
            errors.add('City is required.');
        }
        if (String.isBlank(request.billingState)) {
            errors.add('State is required.');
        }
        if (String.isBlank(request.billingPostalCode)) {
            errors.add('Zip Code is required.');
        }

        // Contact Email is required
        if (String.isBlank(request.contactEmail)) {
            errors.add('Contact Email is required.');
        } else if (!isValidEmail(request.contactEmail)) {
            errors.add('Invalid email format.');
        }

        // Contact Phone is required
        if (String.isBlank(request.contactPhone)) {
            errors.add('Contact Phone Number is required.');
        }

        // Validate FEIN format if provided (XX-XXXXXXX)
        if (String.isNotBlank(request.fein) && !isValidFEIN(request.fein)) {
            errors.add('Invalid FEIN format. Expected format: XX-XXXXXXX');
        }

        if (!errors.isEmpty()) {
            throw new AuraHandledException(String.join(errors, ' '));
        }
    }

    /**
     * Checks if contact info was provided
     * @param request The request to check
     * @return True if contact info exists
     */
    private static Boolean hasContactInfo(CommercialAccountRequest request) {
        return String.isNotBlank(request.contactFirstName) ||
            String.isNotBlank(request.contactLastName) ||
            String.isNotBlank(request.contactEmail) ||
            String.isNotBlank(request.contactPhone);
    }

    /**
     * Finds potential duplicate accounts by name, FEIN, or phone
     * @param request The request containing search criteria
     * @return List of potential duplicate accounts
     */
    private static List<Account> findPotentialDuplicates(CommercialAccountRequest request) {
        List<String> conditions = new List<String>();

        // Build dynamic SOQL based on available fields
        if (String.isNotBlank(request.businessName)) {
            conditions.add('Name = :businessName');
        }

        if (String.isNotBlank(request.fein)) {
            conditions.add('VRNA__Federal_TaxID__c = :fein');
        }

        if (String.isNotBlank(request.businessPhone)) {
            conditions.add('Phone = :phone');
        }

        if (conditions.isEmpty()) {
            return new List<Account>();
        }

        String businessName = request.businessName;
        String fein = request.fein;
        String phone = request.businessPhone;

        String query =
            'SELECT Id, Name, VRNA__Federal_TaxID__c, Phone, BillingCity, BillingState, RecordType.Name ' +
            'FROM Account ' +
            'WHERE (' +
            String.join(conditions, ' OR ') +
            ') ' +
            'AND RecordType.DeveloperName LIKE \'%Business%\' ' +
            'WITH SECURITY_ENFORCED ' +
            'LIMIT 10';

        return Database.query(query);
    }

    /**
     * Gets or creates a NAICS code record
     * @param request The request containing NAICS data
     * @return The ID of the NAICS code record
     */
    private static Id getOrCreateNaicsCode(CommercialAccountRequest request) {
        // First, try to find existing NAICS code record
        List<Business_NAICS_Code__c> existingCodes = [
            SELECT Id
            FROM Business_NAICS_Code__c
            WHERE NAICS_Code__c = :request.naicsCode
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (!existingCodes.isEmpty()) {
            return existingCodes[0].Id;
        }

        // Create new NAICS code record
        Business_NAICS_Code__c naicsRecord = new Business_NAICS_Code__c(
            NAICS_Code__c = request.naicsCode,
            NAICS_Description__c = request.naicsDescription,
            NAICS_SIC__c = request.sicCode,
            Industry_Title__c = request.nationalIndustryTitle
        );

        insert naicsRecord;
        return naicsRecord.Id;
    }

    /**
     * Builds an Account record from the request
     * @param request The creation request
     * @param naicsLookupId The ID of the NAICS code lookup record
     * @return Configured Account record
     */
    private static Account buildAccountFromRequest(CommercialAccountRequest request, Id naicsLookupId) {
        Account acc = new Account();

        // Lead Information
        acc.Lead_Source__c = request.leadSource;
        // Partner_Name__c may not exist in all orgs — check schema before setting
        if (Schema.SObjectType.Account.fields.getMap().containsKey('Partner_Name__c')) {
            acc.put('Partner_Name__c', request.partnerName);
        }

        // Basic Info
        acc.Name = request.businessName;
        acc.VRNA__Date_Business_Started__c = request.dateBusinessStarted;
        acc.Phone = request.businessPhone;
        acc.VRNA__Federal_TaxID__c = request.fein;

        // NAICS Code lookup
        if (naicsLookupId != null) {
            acc.Business_NAICS_Code__c = naicsLookupId;
        }

        // Address - use StateCode and CountryCode for orgs with State/Country Picklists enabled
        acc.BillingStreet = request.billingStreet;
        acc.BillingCity = request.billingCity;
        acc.BillingStateCode = request.billingState;
        acc.BillingPostalCode = request.billingPostalCode;
        acc.BillingCountryCode = String.isNotBlank(request.billingCountry) ? request.billingCountry : 'US';

        // Record Type - Commercial/Business
        acc.RecordTypeId = getCommercialRecordTypeId();

        // Owner
        acc.OwnerId = UserInfo.getUserId();

        // Creation Source
        acc.Creation_Source__c = 'QuickCreate';

        return acc;
    }

    /**
     * Builds a Contact record from the request
     * @param request The creation request
     * @param accountId The ID of the parent account
     * @return Configured Contact record
     */
    private static Contact buildContactFromRequest(CommercialAccountRequest request, Id accountId) {
        Contact con = new Contact();

        con.AccountId = accountId;
        con.FirstName = request.contactFirstName;
        con.LastName = String.isNotBlank(request.contactLastName) ? request.contactLastName : 'Unknown';
        con.Email = request.contactEmail;
        con.Phone = request.contactPhone;

        // Copy billing address to mailing address - use StateCode and CountryCode
        con.MailingStreet = request.billingStreet;
        con.MailingCity = request.billingCity;
        con.MailingStateCode = request.billingState;
        con.MailingPostalCode = request.billingPostalCode;
        con.MailingCountryCode = String.isNotBlank(request.billingCountry) ? request.billingCountry : 'US';

        return con;
    }

    /**
     * Gets the Commercial/Business Account record type ID
     * @return Record Type ID
     */
    private static Id getCommercialRecordTypeId() {
        Map<String, Schema.RecordTypeInfo> rtInfos = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();

        // Try record type names in priority order
        List<String> possibleNames = new List<String>{
            'VRNA__Business_Account_Suspect_Prospect',
            'Business_Account_Suspect_Prospect',
            'Commercial',
            'Business_Account',
            'Business'
        };

        for (String rtName : possibleNames) {
            if (rtInfos.containsKey(rtName)) {
                return rtInfos.get(rtName).getRecordTypeId();
            }
        }

        // Log when falling back to Master — this should be investigated per-environment
        Logger.error(
            'CommercialAccountCreationController: No commercial record type found. Tried: ' +
                String.join(possibleNames, ', ') +
                '. Falling back to Master record type.'
        );
        Logger.saveLog();
        return rtInfos.get('Master')?.getRecordTypeId();
    }

    /**
     * Creates an activity task for the account creation
     * @param accountId The ID of the created account
     * @param contactId The ID of the created contact
     */
    private static void createAccountCreationActivity(Id accountId, Id contactId) {
        Task task = new Task();
        task.Subject = 'Commercial Account Created via Quick Create';
        task.Status = 'Completed';
        task.Priority = 'Normal';
        task.WhatId = accountId;
        task.WhoId = contactId;
        task.ActivityDate = Date.today();
        task.Description = 'This commercial account was created using the Quick Create flow.';
        task.OwnerId = UserInfo.getUserId();

        try {
            insert task;
        } catch (Exception e) {
            Logger.error(
                'CommercialAccountCreationController: Failed to create account creation activity task for Account ' +
                    accountId +
                    ': ' +
                    e.getMessage()
            );
            Logger.saveLog();
        }
    }

    /**
     * Validates email format using regex
     * @param email The email to validate
     * @return True if valid format
     */
    private static Boolean isValidEmail(String email) {
        if (String.isBlank(email)) {
            return false;
        }
        // Basic email pattern validation
        String emailPattern = '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$';
        Pattern p = Pattern.compile(emailPattern);
        Matcher m = p.matcher(email);
        return m.matches();
    }

    /**
     * Validates FEIN format (XX-XXXXXXX)
     * @param fein The FEIN to validate
     * @return True if valid format
     */
    private static Boolean isValidFEIN(String fein) {
        if (String.isBlank(fein)) {
            return false;
        }
        // FEIN pattern: XX-XXXXXXX (2 digits, hyphen, 7 digits)
        String feinPattern = '^\\d{2}-\\d{7}$';
        Pattern p = Pattern.compile(feinPattern);
        Matcher m = p.matcher(fein);
        return m.matches();
    }
}
