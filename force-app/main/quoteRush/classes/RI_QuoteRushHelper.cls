/**
 * Helper class for QuoteRush functionality
 * @description Provides utility methods for user operations, account data retrieval, and permission checks
 */
public with sharing class RI_QuoteRushHelper {
    // Cache the settings to avoid repeated calls to getOrgDefaults()
    private static RI_QuoteRush__c cachedCustomSetting;

    /**
     * Gets the current user information
     * @description Retrieves the current user record with Id and Email fields
     * @return User Current user record with Id and Email
     */
    public static User getCurrentUser() {
        Id currentUserId = UserInfo.getUserId();

        // Check if User object is accessible
        if (!Schema.sObjectType.User.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access User records');
        }

        // Check field-level security for User fields
        List<String> userFields = new List<String>{ 'Id', 'Email' };
        for (String fieldName : userFields) {
            if (!Schema.sObjectType.User.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access User field: ' + fieldName);
            }
        }

        return [SELECT Id, Email FROM User WHERE Id = :currentUserId LIMIT 1];
    }

    /**
     * Retrieves account information for QuoteRush processing
     * @description Fetches account record with all necessary fields for QuoteRush functionality
     * @param accountId The ID of the account to retrieve
     * @return Account Account record with relevant fields for QuoteRush
     */
    public static Account getAccount(Id accountId) {
        // Check if Account object is accessible
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }

        // Check field-level security for Account fields
        List<String> accountFields = new List<String>{
            'Id',
            'VRNA__First_Name__c',
            'VRNA__Last_Name__c',
            'VRNA__Email__c',
            'Normalized_Phone_Number__c',
            'VRNA__Gender__c',
            'ShippingStreet',
            'ShippingCity',
            'ShippingStateCode',
            'ShippingPostalCode',
            'ShippingCountryCode'
        };

        for (String fieldName : accountFields) {
            if (!Schema.sObjectType.Account.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Account field: ' + fieldName);
            }
        }

        return [
            SELECT
                Id,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Normalized_Phone_Number__c,
                VRNA__Gender__c,
                ShippingStreet,
                ShippingCity,
                ShippingStateCode,
                ShippingPostalCode,
                ShippingCountryCode
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];
    }

    /**
     * Creates a ClientDTO from Account and User data
     * @description Transforms Account and User records into a ClientDTO for QuoteRush processing
     * @param account The account record to convert
     * @param currentUser The current user record
     * @return RI_QuoteRushDTO.ClientDTO The populated client DTO
     */
    public static RI_QuoteRushDTO.ClientDTO createClientDTO(Account account, User currentUser) {
        RI_QuoteRushDTO.ClientDTO client = new RI_QuoteRushDTO.ClientDTO();
        client.NameFirst = account.VRNA__First_Name__c;
        client.NameLast = account.VRNA__Last_Name__c;
        client.EmailAddress = account.VRNA__Email__c;
        client.PhoneNumber = account.Normalized_Phone_Number__c;
        client.Gender = account.VRNA__Gender__c;
        client.Address = account.ShippingStreet;
        client.City = account.ShippingCity;
        client.State = account.ShippingStateCode;
        client.Zip = account.ShippingPostalCode;
        client.Country = account.ShippingCountryCode;
        client.EntityType = 'Individual';
        client.Assigned = currentUser.Email;
        return client;
    }

    /**
     * Gets the QuoteRush settings, using a cached version if available
     * @description Retrieves custom settings for QuoteRush configuration, implements caching to avoid repeated queries
     * @return RI_QuoteRush__c The settings
     */
    public static RI_QuoteRush__c getCustomSetting() {
        if (cachedCustomSetting != null) {
            return cachedCustomSetting;
        }
        RI_QuoteRush__c settings = RI_QuoteRush__c.getOrgDefaults();
        cachedCustomSetting = settings;
        return settings;
    }

    /**
     * Calculates expiration date based on effective date and number of months
     * @description Computes the expiration date by adding specified months to the effective date, adjusting for month-end dates
     * @param effectiveDate The starting date for calculation
     * @param months Number of months to add
     * @return Date The calculated expiration date
     */
    public static Date calculateExpirationDate(Date effectiveDate, Integer months) {
        if (effectiveDate == null) {
            return null;
        }
        Date tempDate = effectiveDate.addMonths(months);
        Date expirationDate;
        if (tempDate.day() != effectiveDate.day()) {
            expirationDate = tempDate;
        } else {
            expirationDate = tempDate.addDays(-1);
        }
        return expirationDate;
    }

    /**
     * Checks if the current user has access (Create, Read, Update) to the specified SObject type
     * @description Validates user permissions for a given SObject, checking accessibility, createability, and updateability
     * @param objectApiName The API name of the SObject to check permissions for
     * @return Boolean true if user has needed access, false otherwise
     */
    public static Boolean hasObjectAccess(String objectApiName) {
        try {
            // Get the SObject type from the global describe
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectApiName);

            if (sObjectType == null) {
                Logger.info('Object type not found: ' + objectApiName);
                return false;
            }

            // Get the describe result for the SObject - using newInstance() to avoid eager loading
            Schema.DescribeSObjectResult objectDescribe = sObjectType.newSObject().getSObjectType().getDescribe();

            // Check if user has Create, Read, Update permissions
            Boolean hasAccess =
                objectDescribe.isAccessible() &&
                objectDescribe.isCreateable() &&
                objectDescribe.isUpdateable();

            Logger.info('Permission check for ' + objectApiName + ': ' + hasAccess);
            return hasAccess;
        } catch (Exception e) {
            Logger.info('Error checking permissions for ' + objectApiName + ': ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Retrieves a map of Quote Rush carrier names to NAIC codes.
     * This method queries the QuoteRush_Carrier_Mapper__mdt custom metadata type
     * to get the NAIC codes for the provided carrier names and state.
     *
     * @param carrierNames Set of carrier names to lookup
     * @param state State code to filter carrier mappings
     * @return Map<String, String> Map of carrier names to their corresponding NAIC codes
     */
    public static Map<String, String> getQuoteRushCarrierMappers(Set<String> carrierNames, String state) {
        if (Test.isRunningTest()) {
            return getMockQuoteRushCarrierMappers(carrierNames);
        }
        Map<String, String> quoteRushToNaic = new Map<String, String>();
        if (!Schema.sObjectType.QuoteRush_Carrier_Mapper__mdt.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access QuoteRush Carrier Mapper records');
        }
        for (QuoteRush_Carrier_Mapper__mdt quoteRushCarrierMapper : [
            SELECT QuoteRush_Carrier_Name__c, NAIC__c, StateCode__c
            FROM QuoteRush_Carrier_Mapper__mdt
            WHERE QuoteRush_Carrier_Name__c IN :carrierNames AND StateCode__c = :state
        ]) {
            quoteRushToNaic.put(quoteRushCarrierMapper.QuoteRush_Carrier_Name__c, quoteRushCarrierMapper.NAIC__c);
        }
        return quoteRushToNaic;
    }

    /**
     * @description Provides mock carrier account mappings for testing.
     * This method returns predefined mappings when running in test context.
     *
     * @param carrierNames Set of carrier names to lookup
     * @return Map<String, String> Mock map of carrier names to NAIC codes
     */
    private static Map<String, String> getMockQuoteRushCarrierMappers(Set<String> carrierNames) {
        Map<String, String> mockQuoteRushCarrierMappers = new Map<String, String>();
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }
        List<Account> testAccounts = [SELECT Id, Name, VRNA__NAIC__c FROM Account WHERE Name IN :carrierNames];
        for (Account account : testAccounts) {
            mockQuoteRushCarrierMappers.put(account.Name, account.VRNA__NAIC__c);
        }
        return mockQuoteRushCarrierMappers;
    }

    /**
     * Gets the quotes to process based on the policy type
     * @description Retrieves the quotes to process based on the policy type
     * @param leadInfo The lead information containing quotes from Quote Rush
     * @param policyType The policy type to process
     * @return List<RI_QuoteRushDTO.QuoteDTO> The quotes to process
     */
    public static List<RI_QuoteRushDTO.QuoteDTO> getQuotesToProcess(
        RI_QuoteRushDTO.LeadInfoDTO leadInfo,
        String policyType
    ) {
        if (
            policyType == 'Homeowners' ||
            policyType == 'Renters' ||
            policyType == 'Condominium' ||
            policyType == 'Dwelling Fire'
        ) {
            return leadInfo.PropertyQuotes;
        } else if (policyType == 'Personal Auto') {
            return leadInfo.AutoQuotes;
        } else if (policyType == 'Flood') {
            return leadInfo.FloodQuotes;
        } else {
            return null;
        }
    }
}
