/**
 * @description Controller class that manages Briza carrier credentials and availability.
 * This class provides functionality to retrieve and process carrier information
 * along with their credential status for a specific brokerage.
 *
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaCredentialController {
    /**
     * @description Returns the credential keys map filtered to only include keys that exist in Carrier_Mapper__mdt with Rater__c = 'Briza'
     * @return Map<String, List<String>> The credential keys map
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, List<Map<String, String>>> getCredentialKeys() {
        Map<String, List<Map<String, String>>> credentialKeys = RI_BrizaConfig.PUBLIC_CREDENTIAL_KEYS;
        Map<String, String> brizaCarrierMappers = RI_BrizaHelper.getBrizaCarrierMappers(credentialKeys.keySet());
        Map<String, List<Map<String, String>>> filteredCredentialKeys = new Map<String, List<Map<String, String>>>();
        for (String key : credentialKeys.keySet()) {
            if (brizaCarrierMappers.containsKey(key)) {
                filteredCredentialKeys.put(key, credentialKeys.get(key));
            }
        }
        return filteredCredentialKeys;
    }

    /**
     * @description Retrieves the list of available carriers with their credential information
     * for a specific brokerage. This method combines carrier data from Briza underwriters
     * with existing credential information to provide a comprehensive view of carrier availability.
     *
     * @param brokerageId The ID of the brokerage to retrieve carriers for
     * @return List<RI_BrizaDTO.CredentialWrapperDTO> A list of credential wrapper objects
     *         containing carrier information and their availability status
     *
     *
     * @throws CalloutException If there's an error communicating with the Briza API
     * @throws System.Exception If there's an error processing the data
     */
    @AuraEnabled
    public static List<RI_BrizaDTO.CredentialWrapperDTO> getAvailableCarriers(String brokerageId) {
        List<RI_BrizaDTO.UnderwriterDTO> brizaCarriers = RI_BrizaService.getUnderwriters();
        List<RI_BrizaDTO.UnderwriterDTO> filteredCarriers = filterCarriers(brizaCarriers);
        List<RI_BrizaDTO.CredentialDTO> brizaCredentials = RI_BrizaService.getCredentials(brokerageId);

        List<RI_BrizaDTO.CredentialWrapperDTO> brizaCredentialWrappers = buildCredentialWrappers(
            filteredCarriers,
            brizaCredentials
        );

        return brizaCredentialWrappers;
    }

    /**
     * @description Filters the list of carriers to only include those which are supported by Renegade
     * and have a credential key in the CREDENTIAL_KEYS map
     *
     * @param brizaCarriers List of underwriter DTOs containing carrier information
     * @return List<RI_BrizaDTO.UnderwriterDTO> A list of filtered carriers
     */
    private static List<RI_BrizaDTO.UnderwriterDTO> filterCarriers(List<RI_BrizaDTO.UnderwriterDTO> brizaCarriers) {
        List<RI_BrizaDTO.UnderwriterDTO> filteredCarriers = new List<RI_BrizaDTO.UnderwriterDTO>();
        Map<String, List<Map<String, String>>> credentialKeys = getCredentialKeys();
        for (RI_BrizaDTO.UnderwriterDTO carrier : brizaCarriers) {
            if (credentialKeys.containsKey(carrier.slug)) {
                filteredCarriers.add(carrier);
            }
        }
        return filteredCarriers;
    }

    /**
     * @description Retrieves the brokerage ID for the current user. If the user does not have a
     * brokerage ID, it creates a new brokerage and updates the user record with the new ID.
     *
     * @return String The brokerage ID for the current user
     */
    @AuraEnabled
    public static String getBrokerageId() {
        User user = RI_BrizaUserHelper.getUserDetails(UserInfo.getUserId());
        if (user.Briza_BrokerageId__c == null) {
            throw RI_BrizaCalloutUtility.throwException('Brokerage ID not found for user: ' + user.Name);
            // brokerageId = RI_BrizaService.createBrokerage(user);
        } else {
            return user.Briza_BrokerageId__c;
        }
    }

    /**
     * @description Private helper method that builds credential wrapper objects by combining
     * carrier information with their corresponding credential data. This method creates a
     * unified view of carriers showing both their basic information and credential status.
     *
     * @param carriers List of underwriter/carrier DTOs containing carrier information
     * @param credentials List of credential DTOs containing credential information for the brokerage
     * @return List<RI_BrizaDTO.CredentialWrapperDTO> A list of wrapper objects combining
     *         carrier and credential information
     *
     * @details The method performs the following operations:
     *          1. Creates a map of credentials indexed by underwriter ID for efficient lookup
     *          2. Iterates through all carriers and creates wrapper objects
     *          3. Populates carrier information (ID, name, logo URL, slug)
     *          4. Sets credential information and availability status if credentials exist
     *          5. Marks carriers as unavailable if no credentials are found
     */
    private static List<RI_BrizaDTO.CredentialWrapperDTO> buildCredentialWrappers(
        List<RI_BrizaDTO.UnderwriterDTO> carriers,
        List<RI_BrizaDTO.CredentialDTO> credentials
    ) {
        List<RI_BrizaDTO.CredentialWrapperDTO> wrappers = new List<RI_BrizaDTO.CredentialWrapperDTO>();
        Map<String, RI_BrizaDTO.CredentialDTO> credentialMap = new Map<String, RI_BrizaDTO.CredentialDTO>();

        // Create a map of credentials indexed by underwriter ID for efficient lookup
        for (RI_BrizaDTO.CredentialDTO credential : credentials) {
            credentialMap.put(credential.underwriterId, credential);
        }

        // Build wrapper objects for each carrier
        for (RI_BrizaDTO.UnderwriterDTO carrier : carriers) {
            RI_BrizaDTO.CredentialWrapperDTO wrapper = new RI_BrizaDTO.CredentialWrapperDTO();

            // Set carrier information
            wrapper.carrierId = carrier.id;
            wrapper.carrierName = carrier.name;
            wrapper.carrierLogoUrl = carrier.logoUrl;
            wrapper.carrierSlug = carrier.slug;

            // Check if credentials exist for this carrier
            if (credentialMap.containsKey(carrier.id)) {
                RI_BrizaDTO.CredentialDTO credential = credentialMap.get(carrier.id);
                wrapper.credentialId = credential.id;
                wrapper.isCredentialAvailable = true;
                wrapper.brokerageId = credential.brokerageId;
                wrapper.credentials = credential.credentials;
            } else {
                wrapper.isCredentialAvailable = false;
            }

            wrappers.add(wrapper);
        }

        return wrappers;
    }

    /**
     * @description Updates a credential for a specific brokerage.
     *
     * @param brokerageId The ID of the brokerage to update the credential for
     * @param credentialId The ID of the credential to update
     * @param requestBody The request body containing the public credentials to update
     * @return Boolean True if the credential was updated successfully, false otherwise
     */
    @AuraEnabled
    public static Boolean updateCredential(String brokerageId, String credentialId, Map<String, Object> requestBody) {
        Map<String, Object> mergedRequestBody = mergeCredentialsWithPrivateFields(requestBody);
        return RI_BrizaService.updateCredential(brokerageId, credentialId, mergedRequestBody);
    }

    /**
     * @description Deletes a credential for a specific brokerage.
     *
     * @param brokerageId The ID of the brokerage to delete the credential for
     * @param credentialId The ID of the credential to delete
     * @return Boolean True if the credential was deleted successfully, false otherwise
     */
    @AuraEnabled
    public static Boolean deleteCredential(String brokerageId, String credentialId) {
        return RI_BrizaService.deleteCredential(brokerageId, credentialId);
    }

    /**
     * @description Creates a new credential for a specific brokerage.
     *
     * @param requestBody The request body containing the public credentials to create
     * @return Boolean True if the credential was created successfully, false otherwise
     */
    @AuraEnabled
    public static Boolean createCredential(Map<String, Object> requestBody) {
        User user = RI_BrizaUserHelper.getUserDetails(UserInfo.getUserId());
        String brokerageId = user.Briza_BrokerageId__c;

        Map<String, Object> mergedRequestBody = mergeCredentialsWithPrivateFields(requestBody);
        return RI_BrizaService.createCredential(brokerageId, mergedRequestBody);
    }

    /**
     * @description Helper method that merges public credential fields with private fields from metadata.
     * This method extracts the carrier slug from the request body, checks if the carrier has private
     * credential fields configured, retrieves them from metadata if available, and merges them with
     * the public fields to create a complete credential payload.
     *
     * @param requestBody The request body containing public credentials and carrier identification
     * @return Map<String, Object> Merged request body with both public and private credential fields
     * @throws CalloutException If carrier slug is missing or invalid
     */
    private static Map<String, Object> mergeCredentialsWithPrivateFields(Map<String, Object> requestBody) {
        String carrierSlug = (String) requestBody.get('underwriterSlug');
        if (String.isBlank(carrierSlug)) {
            throw RI_BrizaCalloutUtility.throwException('Carrier slug is required for credential operation');
        }

        Map<String, Object> mergedRequestBody = new Map<String, Object>(requestBody);

        Map<String, List<String>> privateCredentialKeys = RI_BrizaConfig.PRIVATE_CREDENTIAL_KEYS;
        if (privateCredentialKeys.containsKey(carrierSlug)) {
            Map<String, String> privateFields = RI_BrizaCredentialMapper.getPrivateCredentials(carrierSlug);

            Object credentialsObj = mergedRequestBody.get('credentials');
            Map<String, Object> credentials = new Map<String, Object>();

            if (credentialsObj != null) {
                // Convert to proper Map<String, Object> safely
                credentials = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(credentialsObj));
            }

            // Append private fields
            credentials.putAll(privateFields);

            // Put updated map back
            mergedRequestBody.put('credentials', credentials);
            // Remove the carrier slug from the request body
            mergedRequestBody.remove('underwriterSlug');
        }

        return mergedRequestBody;
    }
}
