/**
 * @description Service class for Briza credential operations.
 * Handles mapping of private credential fields from metadata to API field names
 * and merging public and private credentials.
 *
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaCredentialService {
    /**
     * @description Merges public credential fields with private fields from metadata.
     * This method extracts the carrier slug from the request body, checks if the carrier has private
     * credential fields configured, retrieves them from metadata if available, and merges them with
     * the public fields to create a complete credential payload.
     *
     * @param requestBody The request body containing public credentials and carrier identification
     * @return Map<String, Object> Merged request body with both public and private credential fields
     * @throws AuraHandledException If carrier slug is missing or invalid
     */
    public static Map<String, Object> mergePrivateCredentials(Map<String, Object> requestBody) {
        // Validate input
        validateRequestInput(requestBody);

        // Extract carrier name and credentials
        String carrierName = extractCarrierName(requestBody);
        Map<String, Object> credentials = extractCredentials(requestBody);

        // Merge private credentials if available
        if (hasPrivateCredentials(carrierName)) {
            Map<String, String> privateFields = getPrivateCredentials(carrierName);
            credentials.putAll(privateFields);
            requestBody.put('credentials', credentials);
        }

        // Clean up and return
        removeCarrierNameFromRequest(requestBody);
        return requestBody;
    }

    /**
     * @description Validates the request body input
     * @param requestBody The request body to validate
     * @throws AuraHandledException If validation fails
     */
    private static void validateRequestInput(Map<String, Object> requestBody) {
        if (requestBody == null) {
            throw RI_BrizaCalloutUtility.throwException('Request body cannot be null');
        }
    }

    /**
     * @description Extracts and validates the carrier name from the request body
     * @param requestBody The request body containing the carrier name
     * @return String The carrier name
     * @throws AuraHandledException If carrier name is missing or invalid
     */
    private static String extractCarrierName(Map<String, Object> requestBody) {
        String carrierName = (String) requestBody.get('underwriterSlug');
        if (String.isBlank(carrierName)) {
            throw RI_BrizaCalloutUtility.throwException('Carrier Name is required for credential operation');
        }
        return carrierName;
    }

    /**
     * @description Extracts and validates credentials from the request body
     * @param requestBody The request body containing credentials
     * @return Map<String, Object> The credentials map
     * @throws AuraHandledException If credentials are missing or invalid
     */
    private static Map<String, Object> extractCredentials(Map<String, Object> requestBody) {
        Object credentialsObj = requestBody.get('credentials');
        if (credentialsObj == null) {
            throw RI_BrizaCalloutUtility.throwException('Credentials are required for credential operation');
        }

        Map<String, Object> credentials = extractCredentialsMap(credentialsObj);
        if (credentials.isEmpty()) {
            throw RI_BrizaCalloutUtility.throwException('Credentials are required for credential operation');
        }

        return credentials;
    }

    /**
     * @description Checks if the carrier has private credentials configured
     * @param carrierName The carrier slug to check
     * @return Boolean True if private credentials are configured for this carrier
     */
    private static Boolean hasPrivateCredentials(String carrierName) {
        Map<String, List<String>> privateCredentialKeys = RI_BrizaConfig.PRIVATE_CREDENTIAL_KEYS;
        return privateCredentialKeys.containsKey(carrierName);
    }

    /**
     * @description Retrieves private credential fields from Carrier_Mapper__mdt metadata for a specific carrier
     * and maps them to their corresponding API field names based on the private credential configuration.
     *
     * @param carrierName The carrier slug to lookup private credentials for
     * @return Map<String, String> Map with API field names as keys and metadata field values as values
     * @throws SecurityException If insufficient permissions to access Carrier_Mapper__mdt metadata
     */
    private static Map<String, String> getPrivateCredentials(String carrierName) {
        Carrier_Mapper__mdt carrierMapper = queryCarrierMapper(carrierName);
        if (carrierMapper == null) {
            return new Map<String, String>();
        }

        return buildPrivateCredentialsMap(carrierName, carrierMapper);
    }

    /**
     * @description Removes the carrier slug from the request body as it's no longer needed
     * @param requestBody The request body to clean up
     */
    private static void removeCarrierNameFromRequest(Map<String, Object> requestBody) {
        requestBody.remove('underwriterSlug');
    }

    /**
     * @description Queries the Carrier_Mapper__mdt metadata for the specified carrier
     * @param carrierName The carrier slug to query for
     * @return Carrier_Mapper__mdt The carrier mapper record, or null if not found
     */
    private static Carrier_Mapper__mdt queryCarrierMapper(String carrierName) {
        if (!Schema.sObjectType.Carrier_Mapper__mdt.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Carrier Mapper metadata records');
        }
        List<Carrier_Mapper__mdt> carrierMappers = [
            SELECT Credential1__c, Credential2__c
            FROM Carrier_Mapper__mdt
            WHERE Carrier_Name__c = :carrierName AND Rater__c = 'Briza'
            LIMIT 1
        ];

        return carrierMappers.isEmpty() ? null : carrierMappers[0];
    }

    /**
     * @description Builds the private credentials map by mapping metadata values to API field names
     * @param carrierName The carrier slug
     * @param carrierMapper The carrier mapper metadata record
     * @return Map<String, String> Map with API field names as keys and metadata values as values
     */
    private static Map<String, String> buildPrivateCredentialsMap(
        String carrierName,
        Carrier_Mapper__mdt carrierMapper
    ) {
        Map<String, String> privateFields = new Map<String, String>();

        Map<String, List<String>> privateCredentialKeys = RI_BrizaConfig.PRIVATE_CREDENTIAL_KEYS;
        if (!privateCredentialKeys.containsKey(carrierName)) {
            return privateFields;
        }

        List<String> apiFieldNames = privateCredentialKeys.get(carrierName);
        privateFields.putAll(mapMetadataToApiFields(apiFieldNames, carrierMapper));

        return privateFields;
    }

    /**
     * @description Extracts and converts credentials object to a proper Map<String, Object>
     * @param credentialsObj The credentials object from the request body
     * @return Map<String, Object> The credentials as a map
     */
    private static Map<String, Object> extractCredentialsMap(Object credentialsObj) {
        Map<String, Object> credentials = new Map<String, Object>();

        if (credentialsObj != null) {
            // Convert to proper Map<String, Object> safely
            credentials = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(credentialsObj));
        }

        return credentials;
    }

    /**
     * @description Maps metadata credential values to API field names using a more readable approach.
     * @param apiFieldNames List of API field names associated with the carrier
     * @param carrierMapper Carrier_Mapper__mdt record containing credential values
     * @return Map<String, String> Mapped key-value pairs
     */
    private static Map<String, String> mapMetadataToApiFields(
        List<String> apiFieldNames,
        Carrier_Mapper__mdt carrierMapper
    ) {
        Map<String, String> result = new Map<String, String>();

        if (apiFieldNames == null || apiFieldNames.isEmpty()) {
            return result;
        }

        // Map each API field name to its corresponding metadata value
        for (Integer i = 0; i < apiFieldNames.size(); i++) {
            String apiFieldName = apiFieldNames[i];
            String metadataValue = getMetadataValueByIndex(carrierMapper, i);

            if (String.isNotBlank(metadataValue)) {
                result.put(apiFieldName, metadataValue);
            }
        }

        return result;
    }

    /**
     * @description Gets the metadata value by index from the carrier mapper
     * @param carrierMapper The carrier mapper metadata record
     * @param index The index of the credential field (0 for Credential1__c, 1 for Credential2__c)
     * @return String The metadata value, or null if not found
     */
    private static String getMetadataValueByIndex(Carrier_Mapper__mdt carrierMapper, Integer index) {
        switch on index {
            when 0 {
                return carrierMapper.Credential1__c;
            }
            when 1 {
                return carrierMapper.Credential2__c;
            }
            when else {
                return null;
            }
        }
    }
}
