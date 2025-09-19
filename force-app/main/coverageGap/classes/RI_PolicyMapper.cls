/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Utility class for mapping policy-related data into normalized DTO structures.
 *              Handles policy information, mailing address, and premium mapping.
 */
public with sharing class RI_PolicyMapper {

    /**
     * @description Maps policy information to DTO structure
     * @param policy The VRNA__Policy__c record to map
     * @return Map<String, Object> containing policy information
     */
    public static Map<String, Object> mapPolicyToDto(VRNA__Policy__c policy) {
        Map<String, Object> policyMap = new Map<String, Object>();
        
        if (policy == null) {
            return getDefaultPolicyMap();
        }

        // Core policy info
        policyMap.put('carrierName', getSafeString(policy.VRNA__Issuing_Carrier__r?.Name, 'None'));
        policyMap.put('policyNumber', getSafeString(policy.VRNA__Policy_Number__c, 'None'));
        policyMap.put('policyType', getSafeString(policy.VRNA__Policy_Type__c, 'None'));
        policyMap.put('namedInsured', getSafeString(policy.VRNA__Account__r?.Name, 'None'));
        policyMap.put('policyStartDate', getSafeDateString(policy.VRNA__Effective_Date__c, 'None'));
        policyMap.put('policyExpirationDate', getSafeDateString(policy.VRNA__Expiration_Date__c, 'None'));

        // Mailing address
        policyMap.put('mailingAddress', buildMailingAddress(policy.VRNA__Account__r));

        return policyMap;
    }

    /**
     * @description Maps premium information to DTO structure
     * @param policy The VRNA__Policy__c record to extract premium from
     * @return Map<String, Object> containing premium information
     */
    public static Map<String, Object> mapPremiumsToDto(VRNA__Policy__c policy) {
        Map<String, Object> premiums = new Map<String, Object>();
        
        if (policy != null && policy.VRNA__Annualized_Premium__c != null) {
            premiums.put('annualPremium', policy.VRNA__Annualized_Premium__c);
        }
        
        return premiums;
    }

    /**
     * @description Builds mailing address from account shipping information
     * @param account The account record containing shipping information
     * @return String formatted mailing address
     */
    private static String buildMailingAddress(Account account) {
        if (account == null) {
            return 'None';
        }

        String mailingAddress = '';
        
        if (account.ShippingStreet != null) {
            mailingAddress += account.ShippingStreet + ' ';
        }
        if (account.ShippingCity != null) {
            mailingAddress += account.ShippingCity + ' ';
        }
        if (account.ShippingState != null) {
            mailingAddress += account.ShippingState + ' ';
        }
        if (account.ShippingPostalCode != null) {
            mailingAddress += account.ShippingPostalCode;
        }
        
        String trimmedAddress = mailingAddress.trim();
        return String.isNotBlank(trimmedAddress) ? trimmedAddress : 'None';
    }

    /**
     * @description Safely gets string value with fallback
     * @param value The value to check
     * @param defaultValue The default value if value is null or blank
     * @return String the safe string value
     */
    private static String getSafeString(String value, String defaultValue) {
        return String.isNotBlank(value) ? value : defaultValue;
    }

    /**
     * @description Safely gets date as string with fallback
     * @param dateValue The date value to convert
     * @param defaultValue The default value if date is null
     * @return String the date as string or default value
     */
    private static String getSafeDateString(Date dateValue, String defaultValue) {
        return dateValue != null ? String.valueOf(dateValue) : defaultValue;
    }

    /**
     * @description Returns default policy map with 'None' values
     * @return Map<String, Object> default policy map
     */
    private static Map<String, Object> getDefaultPolicyMap() {
        Map<String, Object> defaultMap = new Map<String, Object>();
        defaultMap.put('carrierName', 'None');
        defaultMap.put('policyNumber', 'None');
        defaultMap.put('policyType', 'None');
        defaultMap.put('namedInsured', 'None');
        defaultMap.put('policyStartDate', 'None');
        defaultMap.put('policyExpirationDate', 'None');
        defaultMap.put('mailingAddress', 'None');
        return defaultMap;
    }
}
