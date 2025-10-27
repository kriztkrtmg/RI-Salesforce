/**
 * @description Mapper class for Briza credential operations.
 * Handles mapping of private credential fields from metadata to API field names.
 *
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaCredentialMapper {
    /**
     * @description Retrieves private credential fields from Carrier_Mapper__mdt metadata for a specific carrier
     * and maps them to their corresponding API field names based on the private credential configuration.
     *
     * @param carrierSlug The carrier slug to lookup private credentials for
     * @return Map<String, String> Map with API field names as keys and metadata field values as values
     * @throws SecurityException If insufficient permissions to access Carrier_Mapper__mdt metadata
     */
    public static Map<String, String> getPrivateCredentials(String carrierSlug) {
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
