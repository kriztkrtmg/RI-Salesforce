/**
 * @description Helper class for Briza integration operations.
 * Provides utility methods for managing Briza custom settings, policy operations,
 * pre-application data processing, and carrier mapping functionality.
 *
 * This class handles security permissions and caching for optimal performance
 * while maintaining proper access controls for Salesforce data operations.
 *
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaHelper {
    private static RI_Briza__c cachedCustomSetting;

    /**
     * @description Retrieves and caches the Briza custom settings for the organization.
     * Uses caching to improve performance by avoiding repeated database queries.
     *
     * @return RI_Briza__c The cached or newly retrieved Briza custom settings
     */
    public static RI_Briza__c getCustomSetting() {
        if (cachedCustomSetting != null) {
            return cachedCustomSetting;
        }
        RI_Briza__c settings = RI_Briza__c.getOrgDefaults();
        cachedCustomSetting = settings;
        return settings;
    }

    /**
     * @description Retrieves a policy record with related account information for Briza integration.
     * Performs comprehensive security checks on object and field access permissions
     * before executing the query to ensure data security compliance.
     *
     * @param policyId The Salesforce ID of the policy record to retrieve
     * @return VRNA__Policy__c The policy record with related account information
     * @throws SecurityException If insufficient permissions to access Policy or Account records/fields
     */
    public static VRNA__Policy__c getPolicy(String policyId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }
        List<String> policyFields = new List<String>{
            'Id',
            'Briza_PreApplicationId__c',
            'Briza_ApplicationId__c',
            'Briza_IsQuoteCreated__c',
            'Briza_IsApplicationPatched__c',
            'VRNA__Policy_Issuing_State_picklist__c',
            'VRNA__Effective_Date__c',
            'VRNA__Policy_Type__c',
            'VRNA__Account__c',
            'Number_of_Requote__c',
            'Risk_Address__Street__s',
            'Risk_Address__City__s',
            'Risk_Address__StateCode__s',
            'Risk_Address__PostalCode__s',
            'Risk_Address__CountryCode__s'
        };

        for (String fieldName : policyFields) {
            if (!Schema.sObjectType.VRNA__Policy__c.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Policy field: ' + fieldName);
            }
        }

        List<String> accountFields = new List<String>{
            'Name',
            'BillingStreet',
            'BillingCity',
            'BillingStateCode',
            'BillingPostalCode',
            'BillingCountry',
            'VRNA__Number_of_Employees__c',
            'VRNA__Date_Business_Started__c'
        };
        for (String fieldName : accountFields) {
            if (!Schema.sObjectType.Account.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Account field: ' + fieldName);
            }
        }
        return [
            SELECT
                Id,
                Briza_PreApplicationId__c,
                Briza_ApplicationId__c,
                Briza_IsQuoteCreated__c,
                Briza_IsApplicationPatched__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Policy_Type__c,
                VRNA__Effective_Date__c,
                Number_of_Requote__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s,
                VRNA__Account__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.VRNA__Number_of_Employees__c,
                VRNA__Account__r.VRNA__Date_Business_Started__c,
                VRNA__Account__r.BillingStreet,
                VRNA__Account__r.BillingCity,
                VRNA__Account__r.BillingStateCode,
                VRNA__Account__r.BillingPostalCode,
                VRNA__Account__r.BillingCountry
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
    }

    /**
     * @description Updates a policy record with the provided field values.
     * Performs security checks to ensure the user has appropriate permissions
     * to access and update policy records before performing the update operation.
     *
     * @param policyId The Salesforce ID of the policy record to update
     * @param fieldsToUpdate Map containing field API names as keys and new values to update
     * @throws SecurityException If insufficient permissions to access or update Policy records
     */
    public static void updatePolicy(String policyId, Map<String, Object> fieldsToUpdate) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Policy records');
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new SecurityException('Insufficient permissions to update Policy records');
        }

        VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(Id = policyId);
        for (String fieldName : fieldsToUpdate.keySet()) {
            Object fieldValue = fieldsToUpdate.get(fieldName);
            policyToUpdate.put(fieldName, fieldValue);
        }
        update policyToUpdate;
    }

    /**
     * @description Constructs pre-application answer data from policy and account information.
     * Transforms Salesforce data into the format expected by Briza's pre-application API,
     * including business information, location details, and insurance type preferences.
     *
     * @param policyId The Salesforce ID of the policy record to process
     * @return Map<String, Object> Pre-application answers formatted for Briza API consumption
     */
    public static Map<String, Object> getPreApplicationAnswers(String policyId) {
        VRNA__Policy__c policy = getPolicy(policyId);
        Map<String, Object> answerSet = new Map<String, Object>();
        answerSet.put('BusinessName', policy.VRNA__Account__r.Name);
        answerSet.put('NumberOfLocations', 1);
        answerSet.put(
            'RequestedTypesOfInsurance',
            new List<String>{ RI_BrizaConfig.POLICY_TYPE_MAPPING.get(policy.VRNA__Policy_Type__c) }
        );
        answerSet.put(
            'Location1Address',
            new Map<String, String>{
                'street' => policy.Risk_Address__Street__s,
                'secondary' => '',
                'city' => policy.Risk_Address__City__s,
                'region' => policy.Risk_Address__StateCode__s,
                'postalCode' => policy.Risk_Address__PostalCode__s,
                'country' => policy.Risk_Address__CountryCode__s,
                'county' => ''
            }
        );
        return answerSet;
    }

    /**
     * @description Retrieves carrier name to NAIC code mappings from custom metadata.
     * In test context, uses mock data from Account records to simulate the mapping.
     * This method enables integration with Briza by providing standardized carrier identification.
     *
     * @param carrierNames Set of carrier names to lookup NAIC codes for
     * @return Map<String, String> Map with carrier names as keys and corresponding NAIC codes as values
     * @throws SecurityException If insufficient permissions to access the required metadata or Account records
     */
    public static Map<String, String> getBrizaCarrierMappers(Set<String> carrierNames) {
        if (Test.isRunningTest()) {
            return getMockBrizaCarrierMappers(carrierNames);
        }
        Map<String, String> brizaToNaic = new Map<String, String>();
        if (!Schema.sObjectType.Carrier_Mapper__mdt.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Carrier Mapper metadata records');
        }
        for (Carrier_Mapper__mdt brizaCarrierMapper : [
            SELECT Carrier_Name__c, NaicOrGroupCode__c, Rater__c
            FROM Carrier_Mapper__mdt
            WHERE Carrier_Name__c IN :carrierNames AND Rater__c = 'Briza'
        ]) {
            brizaToNaic.put(brizaCarrierMapper.Carrier_Name__c, brizaCarrierMapper.NaicOrGroupCode__c);
        }
        return brizaToNaic;
    }

    /**
     * @description Provides mock carrier mapping data for testing purposes.
     * Uses Account records with NAIC codes to simulate the custom metadata mapping
     * functionality when running in test context.
     *
     * @param carrierNames Set of carrier names to create mock mappings for
     * @return Map<String, String> Mock map with carrier names as keys and NAIC codes as values
     * @throws SecurityException If insufficient permissions to access Account records
     */
    private static Map<String, String> getMockBrizaCarrierMappers(Set<String> carrierNames) {
        Map<String, String> mockBrizaCarrierMappers = new Map<String, String>();
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }
        List<Account> testAccounts = [SELECT Id, Name, VRNA__NAIC__c FROM Account WHERE Name IN :carrierNames];
        for (Account account : testAccounts) {
            mockBrizaCarrierMappers.put(account.Name, account.VRNA__NAIC__c);
        }
        return mockBrizaCarrierMappers;
    }

    /**
     * @description Resets the quote creation status for a policy, allowing for a new quote to be created.
     *
     * @param policyId The Salesforce ID of the policy record to reset
     * @return Boolean True if the operation was successful, false otherwise
     */
    public static Boolean requote(String policyId) {
        Map<String, Object> fieldsToUpdate = new Map<String, Object>{
            'Briza_IsQuoteCreated__c' => false,
            'Quote_Requestor__c' => UserInfo.getUserId(),
            'Quote_Start_Time__c' => System.now()
        };
        try {
            updatePolicy(policyId, fieldsToUpdate);
            return true;
        } catch (Exception e) {
            Logger.error('Error requoting', e);
            Logger.saveLog();
            return false;
        }
    }

    /**
     * @description Resets the quote creation status and application/pre-application IDs for a policy, allowing for a new quote to be created.
     *
     * @param policyId The Salesforce ID of the policy record to reset
     * @return Boolean True if the operation was successful, false otherwise
     */
    public static Boolean restartQuote(String policyId) {
        Map<String, Object> fieldsToUpdate = new Map<String, Object>{
            'Briza_IsQuoteCreated__c' => false,
            'Briza_IsApplicationPatched__c' => false,
            'Briza_ApplicationId__c' => null,
            'Briza_PreApplicationId__c' => null,
            'Quote_Requestor__c' => null,
            'Quote_Start_Time__c' => null
        };
        try {
            updatePolicy(policyId, fieldsToUpdate);
            return true;
        } catch (Exception e) {
            Logger.error('Error restarting quoting', e);
            Logger.saveLog();
            return false;
        }
    }
    /**
     * @description Retrieves private credential fields from Carrier_Mapper__mdt metadata for a specific carrier
     * and maps them to their corresponding API field names based on the private credential configuration.
     * This method delegates field mapping to a private helper method.
     *
     * @param carrierSlug The carrier slug to lookup private credentials for
     * @return Map<String, String> Map with API field names as keys and metadata field values as values
     * @throws SecurityException If insufficient permissions to access Carrier_Mapper__mdt metadata
     */
    public static Map<String, String> getPrivateCredentialFields(String carrierSlug) {
        if (!Schema.sObjectType.Carrier_Mapper__mdt.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Carrier Mapper metadata records');
        }

        List<Carrier_Mapper__mdt> carrierMappers = [
            SELECT Credential1__c, Credential2__c
            FROM Carrier_Mapper__mdt
            WHERE Carrier_Name__c = :carrierSlug AND Rater__c = 'Briza'
            LIMIT 1
        ];

        Map<String, String> privateFields = new Map<String, String>();
        if (!carrierMappers.isEmpty()) {
            Carrier_Mapper__mdt mapper = carrierMappers[0];

            Map<String, List<String>> privateCredentialKeys = RI_BrizaConfig.PRIVATE_CREDENTIAL_KEYS;
            if (privateCredentialKeys.containsKey(carrierSlug)) {
                List<String> apiFieldNames = privateCredentialKeys.get(carrierSlug);
                privateFields.putAll(mapMetadataToApiFields(apiFieldNames, mapper));
            }
        }

        return privateFields;
    }

    /**
     * @description Maps metadata credential values to API field names.
     *
     * @param apiFieldNames List of API field names associated with the carrier
     * @param mapper Carrier_Mapper__mdt record containing credential values
     * @return Map<String, String> Mapped key-value pairs
     */
    private static Map<String, String> mapMetadataToApiFields(List<String> apiFieldNames, Carrier_Mapper__mdt mapper) {
        Map<String, String> result = new Map<String, String>();

        for (Integer i = 0; i < apiFieldNames.size(); i++) {
            String apiFieldName = apiFieldNames[i];
            String metadataValue = null;

            if (i == 0 && String.isNotBlank(mapper.Credential1__c)) {
                metadataValue = mapper.Credential1__c;
            } else if (i == 1 && String.isNotBlank(mapper.Credential2__c)) {
                metadataValue = mapper.Credential2__c;
            }

            if (String.isNotBlank(metadataValue)) {
                result.put(apiFieldName, metadataValue);
            }
        }

        return result;
    }
}
