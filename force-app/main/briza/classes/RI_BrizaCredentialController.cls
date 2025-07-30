/**
 * @description Controller class that manages Briza carrier credentials and availability.
 * This class provides functionality to retrieve and process carrier information
 * along with their credential status for a specific brokerage.
 *
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaCredentialController {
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
        List<RI_BrizaDTO.CredentialDTO> brizaCredentials = RI_BrizaService.getCredentials(brokerageId);

        List<RI_BrizaDTO.CredentialWrapperDTO> brizaCredentialWrappers = buildCredentialWrappers(
            brizaCarriers,
            brizaCredentials
        );

        return brizaCredentialWrappers;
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
        String brokerageId;
        if (user.Briza_BrokerageId__c == null) {
            brokerageId = RI_BrizaService.createBrokerage(user);
        } else {
            brokerageId = user.Briza_BrokerageId__c;
        }
        return brokerageId;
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
     * @param requestBody The request body containing the credentials to update
     * @return Boolean True if the credential was updated successfully, false otherwise
     */
    @AuraEnabled
    public static Boolean updateCredential(String brokerageId, String credentialId, Map<String, String> requestBody) {
        return RI_BrizaService.updateCredential(brokerageId, credentialId, requestBody);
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
     * @param brokerageId The ID of the brokerage to create the credential for
     * @param credentialId The ID of the credential to create
     * @param requestBody The request body containing the credentials to create
     * @return Boolean True if the credential was created successfully, false otherwise
     */
    @AuraEnabled
    public static Boolean createCredential(String brokerageId, Map<String, Object> requestBody) {
        return RI_BrizaService.createCredential(brokerageId, requestBody);
    }
}
