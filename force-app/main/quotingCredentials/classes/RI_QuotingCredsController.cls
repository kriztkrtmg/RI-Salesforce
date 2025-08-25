/**
 * @description       : Controller for managing quoting credentials, including creation, editing,
 *                      deletion, and retrieval of carrier credentials for quoting.
 * @author            : Tridev
 * @group             :
 * @last modified on  : 06-03-2025
 **/
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public with sharing class RI_QuotingCredsController {
    private static final Set<String> SUPPORTED_PRODUCT_CODES = new Set<String>{ 'HOME', 'AUTO' };
    private static RI_EnigmaService enigmaService = new RI_EnigmaServiceImpl();

    /**
     * @description Creates quoting credentials for the current user for all supported products.
     * @param credsRequest JSON string containing credential details (providerId, username, password, agentProducerCode).
     * @return List of RI_QuotingCredsResponse objects representing the result of the creation for each product.
     */
    @AuraEnabled
    //@Deprecated
    //@TODO: Remove this method after testing
    public static List<RI_QuotingCredsResponse> createQuotingCredential(String credsRequest) {
        if (String.isBlank(credsRequest)) {
            return null;
        }

        Map<String, String> credentialMappings = validateAndParseCredentials(credsRequest);

        String userId = UserInfo.getUserId();
        User agentUser = RI_UserHelper.getUserById(userId);
        List<Product2> productList = getProducts();

        return createCredentialsForProducts(productList, agentUser, credentialMappings);
    }

    /**
     * @description Validates and parses the credential request JSON string into a map of credential values.
     * @param credsRequest JSON string containing credential details.
     * @return Map<String, String> containing the parsed credential values.
     * @throws AuraHandledException if required credentials (username, password, providerId) are missing.
     */
    //@Deprecated
    private static Map<String, String> validateAndParseCredentials(String credsRequest) {
        Map<String, String> credentialMappings = (Map<String, String>) JSON.deserialize(
            credsRequest,
            Map<String, String>.class
        );
        String username = credentialMappings.get('username');
        String password = credentialMappings.get('password');
        String providerId = credentialMappings.get('providerId');

        if (String.isBlank(username) || String.isBlank(password) || String.isBlank(providerId)) {
            throw new AuraHandledException('Username, password, and carrier code are required');
        }

        return credentialMappings;
    }

    /**
     * @description Retrieves the list of supported products from the database.
     * Note: The ApexCRUDViolation suppression is used because the Product2 object is a Standard Object
     * And Edit, create, delete, read permission cannot be accessed via Salesforce Platform license which are all of our users
     * @return List<Product2> containing the supported products.
     */
    //@Deprecated
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static List<Product2> getProducts() {
        return [SELECT ProductCode FROM Product2 WHERE ProductCode IN :SUPPORTED_PRODUCT_CODES];
    }

    /**
     * @description Creates quoting credentials for each product in the provided list.
     * @param productList List of products to create credentials for.
     * @param agentUser The user for whom credentials are being created.
     * @param credentialMappings Map containing the credential values.
     * @return List<RI_QuotingCredsResponse> containing the responses from credential creation.
     * @throws AuraHandledException if there is an error during credential creation.
     */
    //@Deprecated
    private static List<RI_QuotingCredsResponse> createCredentialsForProducts(
        List<Product2> productList,
        User agentUser,
        Map<String, String> credentialMappings
    ) {
        List<RI_QuotingCredsResponse> responseList = new List<RI_QuotingCredsResponse>();

        try {
            for (Product2 product : productList) {
                RI_QuotingCredsRequest request = createQuotingCredsRequest(
                    agentUser.Id,
                    product.ProductCode,
                    credentialMappings
                );
                RI_QuotingCredsResponse response = RI_QuotingCredsService.makeQuoteCredsPOSTCall(request);
                responseList.add(response);
            }
        } catch (DMLException ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException(ex.getMessage());
        }

        return responseList;
    }

    /**
     * @description Creates a quoting credentials request object for a specific product.
     * @param userId The ID of the user for whom credentials are being created.
     * @param productCode The product code for which credentials are being created.
     * @param credentialMappings Map containing the credential values.
     * @return RI_QuotingCredsRequest object configured with the provided credentials.
     */
    //@Deprecated
    private static RI_QuotingCredsRequest createQuotingCredsRequest(
        String userId,
        String productCode,
        Map<String, String> credentialMappings
    ) {
        RI_QuotingCredsRequest request = new RI_QuotingCredsRequest();
        request.uid = userId;

        RI_QuotingCredsRequest.QuotingCredential quotingCredential = new RI_QuotingCredsRequest.QuotingCredential();
        quotingCredential.product = productCode;
        quotingCredential.carrierCode = credentialMappings.get('providerId');
        quotingCredential.username = credentialMappings.get('username');
        quotingCredential.agentProducerCode = credentialMappings.get('agentProducerCode');
        quotingCredential.password = RI_QuotingCredsHelper.encryptAndEncodePassword(credentialMappings.get('password'));

        request.agentCredentialDetailList.add(quotingCredential);
        return request;
    }

    /**
     * @description Edits quoting credentials for the current user and specified provider.
     * @param editRequest JSON string containing credential details (providerId, username, password, agentProducerCode).
     * @return List of RI_QuotingCredsResponse objects representing the result of the update for each credential.
     */
    //@Deprecated
    @AuraEnabled
    public static List<RI_QuotingCredsResponse> editQuotingCredential(String editRequest) {
        List<RI_QuotingCredsResponse> responseList = new List<RI_QuotingCredsResponse>();
        try {
            if (String.isBlank(editRequest)) {
                return null;
            }
            // Take the edit request, query out Quoting Credential by Id
            // Create the request and make the callout
            String userId = UserInfo.getUserId();
            User agentUser = RI_UserHelper.getUserById(userId);

            Map<String, String> credentialMappings = (Map<String, String>) JSON.deserialize(
                editRequest,
                Map<String, String>.class
            );

            String providerId = credentialMappings.get('providerId');
            String username = credentialMappings.get('username');
            String password = credentialMappings.get('password');
            String agentProducerCode = credentialMappings.get('agentProducerCode');

            List<RI_QuotingCredsResponse.QuotingCredential> quotingCredentialsBeingUpdated = RI_QuotingCredsHelper.getAllQuotingCredBasedOnUserIdAndCarrierCode(
                userId,
                providerId
            );

            for (RI_QuotingCredsResponse.QuotingCredential quotingCred : quotingCredentialsBeingUpdated) {
                // Now to create the request wrapper to make the callout
                RI_QuotingCredsRequest request = new RI_QuotingCredsRequest();
                request.uid = agentUser.Id;

                RI_QuotingCredsRequest.QuotingCredential quotingCredential = new RI_QuotingCredsRequest.QuotingCredential();
                quotingCredential.product = quotingCred.product;
                quotingCredential.carrierCode = quotingCred.carrierCode;
                quotingCredential.agentProducerCode = agentProducerCode;
                quotingCredential.username = username;
                quotingCredential.password = RI_QuotingCredsHelper.encryptAndEncodePassword(password);

                request.agentCredentialDetailList.add(quotingCredential);
                // Create the request and make the callout
                RI_QuotingCredsResponse response = RI_QuotingCredsService.makeQuoteCredsPUTCall(request);
                responseList.add(response);
            }
        } catch (Exception ex) {
            Logger.error('Error in editQuotingCredential: ' + ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException(ex.getMessage());
        }
        return responseList;
    }

    /**
     * @description Deletes quoting credentials for the current user and specified provider.
     * @param providerId The carrier code (providerId) for which credentials should be deleted.
     * @return List of responses from the delete operation for each credential.
     */
    //@Deprecated
    @AuraEnabled
    public static List<String> deleteQuotingCredential(String providerId) {
        List<String> deleteResponses;
        try {
            if (String.isBlank(providerId)) {
                return null;
            }

            String userId = UserInfo.getUserId();
            List<RI_QuotingCredsResponse.QuotingCredential> quotingCredentialsBeingDeleted = RI_QuotingCredsHelper.getAllQuotingCredBasedOnUserIdAndCarrierCode(
                userId,
                providerId
            );
            deleteResponses = new List<String>();
            if (quotingCredentialsBeingDeleted.size() > 0) {
                for (RI_QuotingCredsResponse.QuotingCredential quotingCredToDelete : quotingCredentialsBeingDeleted) {
                    String deleteResponse = RI_QuotingCredsService.makeQuoteCredsDELETECall(
                        userId,
                        quotingCredToDelete.id
                    );
                    deleteResponses.add(deleteResponse);
                }
            }
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException(ex.getMessage());
        }
        return deleteResponses;
    }

    /**
     * @description Returns a list of carrier credentials wrappers for all available carriers (no filtering by LOB/state).
     * @return List of CarrierCredentialsWrapper objects for all available carriers.
     */
    //@Deprecated
    @AuraEnabled
    public static List<CarrierCredentialsWrapper> getCarriersListForCredentials() {
        return getCarriersListForCredentialsByCarrierName(null);
    }

    /**
     * @description Returns a list of carrier credentials wrappers for carriers eligible for quoting for the given LOB and state.
     * @param lobType The line of business type (e.g., 'PersonalAuto', 'Homeowners').
     * @param stateCode The state code (e.g., 'CA', 'TX').
     * @return List of CarrierCredentialsWrapper objects for eligible carriers.
     */
    @AuraEnabled
    public static List<CarrierCredentialsWrapper> getCarriersForQuoting(String lobType, String stateCode) {
        try {
            String lobCode = getLobCode(lobType);
            List<RI_LOBCarrier> availableCarriers = getAvailableCarriers(lobCode, stateCode);
            Set<String> carrierCodes = extractCarrierCodes(availableCarriers);
            Set<String> carrierCodesWithCredentials = getCarrierCodesWithCredentials(lobType, stateCode, carrierCodes);

            return RI_QuotingCredsHelper.createCarrierWrappers(availableCarriers, carrierCodesWithCredentials);
        } catch (Exception ex) {
            handleError('Error getting carriers for quoting', ex);
            throw new AuraHandledException('Error getting carriers for quoting: ' + ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Gets the LOB code for the given policy type.
     * @param lobType The line of business type.
     * @return String The LOB code.
     */
    private static String getLobCode(String lobType) {
        String lobCode = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(lobType);
        if (String.isBlank(lobCode)) {
            throw new AuraHandledException('Unsupported policy type: ' + lobType);
        }
        return lobCode;
    }

    /**
     * @description Gets available carriers for quoting for the given LOB and state.
     * @param lobCode The LOB code.
     * @param stateCode The state code.
     * @return List<RI_LOBCarrier> List of available carriers.
     */
    private static List<RI_LOBCarrier> getAvailableCarriers(String lobCode, String stateCode) {
        List<RI_LOBCarrier> availableCarriers = RI_ProviderSelector.getEligibleCarriersForQuoting(lobCode, stateCode);
        availableCarriers.sort();
        return availableCarriers;
    }

    /**
     * @description Extracts carrier codes from the list of LOB carriers.
     * @param availableCarriers List of available carriers.
     * @return Set<String> Set of carrier codes.
     */
    private static Set<String> extractCarrierCodes(List<RI_LOBCarrier> availableCarriers) {
        Set<String> carrierCodes = new Set<String>();
        for (RI_LOBCarrier carrier : availableCarriers) {
            carrierCodes.add(carrier.carrierCode);
        }
        return carrierCodes;
    }

    /**
     * @description Gets carrier codes that have credentials for the given LOB and state.
     * @param lobType The line of business type.
     * @param stateCode The state code.
     * @param carrierCodes Set of carrier codes to check.
     * @return Set<String> Set of carrier codes that have credentials.
     */
    private static Set<String> getCarrierCodesWithCredentials(
        String lobType,
        String stateCode,
        Set<String> carrierCodes
    ) {
        RI_EnigmaRequestPayload requestPayload = createEnigmaRequestPayload(lobType, stateCode, carrierCodes);
        return enigmaService.getCarrierCodesThatHaveCredentials(requestPayload);
    }

    /**
     * @description Handles error logging for the method.
     * @param errorMessage The base error message.
     * @param ex The exception that occurred.
     */
    private static void handleError(String errorMessage, Exception ex) {
        Logger.error('Error in getCarriersForQuoting: ' + ex.getMessage(), ex);
        Logger.error('Stack trace: ' + ex.getStackTraceString());
    }

    /**
     * @description Returns a list of carrier credentials wrappers for all available carriers (optionally filtered by carrier name).
     * @param carrierName (Optional) The carrier name to filter by (currently not used).
     * @return List of CarrierCredentialsWrapper objects for all available carriers.
     */
    //@Deprecated
    @AuraEnabled
    public static List<CarrierCredentialsWrapper> getCarriersListForCredentialsByCarrierName(String carrierName) {
        try {
            List<RI_LOBCarrier> availableCarriers = RI_ProviderSelector.getAllAvailableCarriersForCarrierCredentialManagement();
            availableCarriers.sort();

            RI_QuotingCredsResponse allTheResponseForUserId = RI_QuotingCredsService.getAllQuotingCredForUserGETCall(
                UserInfo.getUserId()
            );

            Set<String> createdCarrierCodes = new Set<String>();
            for (
                RI_QuotingCredsResponse.QuotingCredential quotingCredential : allTheResponseForUserId.quotingCredentials
            ) {
                createdCarrierCodes.add(quotingCredential.carrierCode);
            }

            return RI_QuotingCredsHelper.createCarrierWrappers(availableCarriers, createdCarrierCodes);
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * @description Returns a map of credential fields for a given providerId for the current user.
     * @param providerId The carrier code (providerId) for which credentials should be retrieved.
     * @return Map with keys 'username' and 'agentProducerCode' and their values.
     */
    //@Deprecated
    @AuraEnabled(cacheable=false)
    public static Map<String, String> getCarriersCredentialByProviderId(String providerId) {
        Map<String, String> resultMap = new Map<String, String>();
        try {
            Id userId = UserInfo.getUserId();
            RI_QuotingCredsResponse response = RI_QuotingCredsService.makeGetSpecificCredsGETCall(userId, providerId);
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(response));
            List<Object> quotingCredentials = (List<Object>) responseMap.get('quotingCredentials');
            Map<String, Object> quotingCredentialsMap = (Map<String, Object>) quotingCredentials[0];
            resultMap.put('username', (String) quotingCredentialsMap.get('username'));
            resultMap.put('agentProducerCode', (String) quotingCredentialsMap.get('agentProducerCode'));
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException(ex.getMessage());
        }
        return resultMap;
    }

    /**
     * @description Creates an RI_EnigmaRequestPayload object with the specified parameters.
     * @param lobCode The line of business code (e.g., 'HOME', 'AUTO').
     * @param stateCode The state code (e.g., 'GA', 'FL').
     * @param carrierCodes Set of carrier codes to include in the request.
     * @return RI_EnigmaRequestPayload The configured request payload.
     */
    private static RI_EnigmaRequestPayload createEnigmaRequestPayload(
        String lobCode,
        String stateCode,
        Set<String> carrierCodes
    ) {
        RI_EnigmaRequestPayload requestPayload = new RI_EnigmaRequestPayload();
        requestPayload.agentId = UserInfo.getUserId();
        requestPayload.policyTypes = new List<String>{ lobCode };
        requestPayload.states = new List<String>{ stateCode };
        requestPayload.carrierCodes = new List<String>(carrierCodes);
        return requestPayload;
    }

    /**
     * @description Decodes a password for viewing.
     * @param password The password to decode.
     * @return String The decoded password.
     */
    @AuraEnabled
    public static String viewPassword(String password) {
        return RI_QuotingCredsHelper.decryptAndDecodePassword(password);
    }

    /**
     * @description Wrapper class for quoting credential details.
     */
    public class QuotingCredentialWrapper {
        /**
         * @description The unique identifier for the quoting credential.
         */
        @AuraEnabled
        public String id { get; set; }
        /**
         * @description The line of business (LOB) associated with the credential.
         */
        @AuraEnabled
        public String lob { get; set; }
        /**
         * @description The name of the carrier associated with the credential.
         */
        @AuraEnabled
        public String carrierName { get; set; }
        /**
         * @description The external identifier for the credential (if any).
         */
        @AuraEnabled
        public String externalId { get; set; }
    }

    /**
     * @description Wrapper class for carrier credential details.
     */
    public class CarrierCredentialsWrapper {
        /**
         * @description The unique identifier for the carrier credential.
         */
        @AuraEnabled
        public String id { get; set; }
        /**
         * @description The URL of the carrier's logo image.
         */
        @AuraEnabled
        public String imageurl { get; set; }
        /**
         * @description The name of the carrier.
         */
        @AuraEnabled
        public String carriername { get; set; }
        /**
         * @description Indicates whether login credentials need to be set for the carrier.
         */
        @AuraEnabled
        public Boolean setlogin { get; set; }
        /**
         * @description The code identifying the carrier.
         */
        @AuraEnabled
        public String carriercode { get; set; }
        /**
         * @description The label for the sub code required for the carrier (if any).
         */
        @AuraEnabled
        public String subCodeLabel { get; set; }
    }
}
