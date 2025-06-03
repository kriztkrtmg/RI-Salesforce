/**
 * @description       : Controller for managing quoting credentials, including creation, editing, 
 *                      deletion, and retrieval of carrier credentials for quoting.
 * @author            : Tridev
 * @group             : 
 * @last modified on  : 06-03-2025
**/
@SuppressWarnings( 'PMD.ExcessivePublicCount')
public with sharing class RI_QuotingCredsController {
    /**
     * @description Creates quoting credentials for the current user for all supported products.
     * @param credsRequest JSON string containing credential details (providerId, username, password, agentProducerCode).
     * @return List of RI_QuotingCredsResponse objects representing the result of the creation for each product.
     */
    @AuraEnabled
    public static List<RI_QuotingCredsResponse> createQuotingCredential(String credsRequest) {
        List<RI_QuotingCredsResponse> responseList = new List<RI_QuotingCredsResponse>();
        try {
            if (String.isBlank(credsRequest)) {
                return null;
            }
            
            if (!Schema.sObjectType.Product2.fields.ProductCode.isAccessible()) {
                throw new AuraHandledException('You do not have permission to access the ProductCode field.');
            }

            // Grab the current User for UserId and to query out user details
            String userId = UserInfo.getUserId();
            User agentUser = RI_UserHelper.getUserById(userId);        
            
            Set<String> productCodes = new Set<String>{
              	'HOME',
                'AUTO'
            };

            Map<String, String> credentialMappings = (Map<String, String>) JSON.deserialize(credsRequest, Map<String, String>.class);
            String providerId = credentialMappings.get('providerId');
            String username = credentialMappings.get('username');
            String password = credentialMappings.get('password');
            String agentProducerCode = credentialMappings.get('agentProducerCode');

            List<Product2> productList = [SELECT ProductCode FROM Product2 WHERE ProductCode IN: productCodes];
            
            for(Product2 product : productList){
        		RI_QuotingCredsResponse response;
            	RI_QuotingCredsRequest request = new RI_QuotingCredsRequest();
            	request.uid = agentUser.Id;
                RI_QuotingCredsRequest.QuotingCredential quotingCredential = new RI_QuotingCredsRequest.QuotingCredential();
                quotingCredential.product = product.ProductCode;
                quotingCredential.carrierCode = providerId;
                quotingCredential.username = username;
                quotingCredential.agentProducerCode = agentProducerCode;
                quotingCredential.password = RI_QuotingCredsHelper.encryptAndEncodePassword(password);
                request.agentCredentialDetailList.add(quotingCredential);
                response = RI_QuotingCredsService.makeQuoteCredsPOSTCall(request);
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
     * @description Edits quoting credentials for the current user and specified provider.
     * @param editRequest JSON string containing credential details (providerId, username, password, agentProducerCode).
     * @return List of RI_QuotingCredsResponse objects representing the result of the update for each credential.
     */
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

            Map<String, String> credentialMappings = (Map<String, String>) JSON.deserialize(editRequest, Map<String, String>.class);
            
            String providerId = credentialMappings.get('providerId');
            String username = credentialMappings.get('username');
            String password = credentialMappings.get('password');
            String agentProducerCode = credentialMappings.get('agentProducerCode');
            
            
            List<RI_QuotingCredsResponse.QuotingCredential> quotingCredentialsBeingUpdated = getAllQuotingCredBasedOnUserIdAndCarrierCode(userId,providerId);
            
            
            for(RI_QuotingCredsResponse.QuotingCredential quotingCred : quotingCredentialsBeingUpdated){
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
    @AuraEnabled
    public static List<String> deleteQuotingCredential(String providerId) {
        List<String> deleteResponses;
        try {
            if (String.isBlank(providerId)) {
                return null;
            }
            
            String userId = UserInfo.getUserId();
            List<RI_QuotingCredsResponse.QuotingCredential> quotingCredentialsBeingDeleted = getAllQuotingCredBasedOnUserIdAndCarrierCode(userId,providerId);
            deleteResponses = new List<String>();            
            if (quotingCredentialsBeingDeleted.size() > 0) {
                for(RI_QuotingCredsResponse.QuotingCredential quotingCredToDelete : quotingCredentialsBeingDeleted){
                    String deleteResponse = RI_QuotingCredsService.makeQuoteCredsDELETECall(userId,quotingCredToDelete.id);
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
    @AuraEnabled
    public static List<CarrierCredentialsWrapper> getCarriersListForCredentials(){
        return getCarriersListForCredentialsByCarrierName(null);
    }

    /**
     * @description Returns a list of carrier credentials wrappers for carriers eligible for quoting for the given LOB and state.
     * @param lobType The line of business type (e.g., 'PersonalAuto', 'Homeowners').
     * @param stateCode The state code (e.g., 'CA', 'TX').
     * @return List of CarrierCredentialsWrapper objects for eligible carriers.
     */
    @AuraEnabled
    public static List<CarrierCredentialsWrapper> getCarriersForQuoting(String lobType, String stateCode){

        List<CarrierCredentialsWrapper> carriersWrapper = new List<CarrierCredentialsWrapper>();
        try{
            String lobCode = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(lobType);
            if (String.isBlank(lobCode)) {
                throw new AuraHandledException('Unsupported policy type: ' + lobType);
            }
                
            List<RI_LOBCarrier> availableCarriers = getEligibleCarriersForQuoting(lobCode, stateCode);            
            Set<String> userCarrierCodes = getUserCredentialedCarrierCodesByLob(availableCarriers, lobCode);            
            
            Map<String, Carrier_Credential_Management__mdt> carrierCredMetadata = Carrier_Credential_Management__mdt.getAll();
            
            for(RI_LOBCarrier lobCarrier : availableCarriers){
                    CarrierCredentialsWrapper credWrapper = new CarrierCredentialsWrapper();
                    credWrapper.id = lobCarrier.carrierCode;
                    credWrapper.imageurl = lobCarrier.carrierLogo;
                    credWrapper.carriername = lobCarrier.carrierName;
                    credWrapper.carriercode = lobCarrier.carrierCode;
                    credWrapper.setlogin = userCarrierCodes.contains(lobCarrier.carrierCode) ? false : true;
                    if(carrierCredMetadata != null && carrierCredMetadata.containsKey(lobCarrier.carrierCode)){
                        credWrapper.subCodeLabel = 'Enter ' + carrierCredMetadata.get(lobCarrier.carrierCode).SubCode_Label__c;
                    }
                    carriersWrapper.add(credWrapper);
            }
            return carriersWrapper;     
        }
        catch(Exception ex){            
            Logger.error('Error in getCarriersForQuoting: ' + ex.getMessage(), ex);
            Logger.error('Stack trace: ' + ex.getStackTraceString());
            throw new AuraHandledException('Error getting carriers for quoting: ' + ex.getMessage());
        }      
        finally{
            Logger.saveLog();
        }
    }

    /**
     * @description Returns the eligible carriers for quoting for the given LOB code and state code, sorted by default order.
     * @param lobCode The line of business code (e.g., 'HOME', 'AUTO').
     * @param stateCode The state code (e.g., 'CA', 'TX').
     * @return List of RI_LOBCarrier objects eligible for quoting.
     */
    private static List<RI_LOBCarrier> getEligibleCarriersForQuoting(String lobCode, String stateCode){
        List<RI_LOBCarrier> availableCarriers = RI_ProviderSelector.getEligibleCarriersForQuoting(lobCode, stateCode);
        availableCarriers.sort();
        return availableCarriers;
    }

    /**
     * @description Returns the set of carrier codes for which the user already has quoting credentials, for the given carriers and LOB code.
     * @param availableCarriers The list of carriers to check.
     * @param lobCode The line of business code (e.g., 'HOME', 'AUTO').
     * @return Set of carrier codes (String) for which credentials exist for the user.
     */
    private static Set<String> getUserCredentialedCarrierCodesByLob(List<RI_LOBCarrier> availableCarriers, String lobCode) {
        String userId = UserInfo.getUserId();
        List<String> carrierCodes = new List<String>();
        for (RI_LOBCarrier lobCarrier : availableCarriers) {
            carrierCodes.add(lobCarrier.carrierCode);                
        }
        String carrierCodesString = String.join(carrierCodes, ',');
        RI_QuotingCredsResponse userCredentials = RI_QuotingCredsService.makeGetSpecificCredsGETCall(userId, carrierCodesString, lobCode);   
        Set<String> userCredentialedCarrierCodes = new Set<String>();
        if (userCredentials != null && userCredentials.quotingCredentials != null) {
            for(RI_QuotingCredsResponse.QuotingCredential creds : userCredentials.quotingCredentials){
                userCredentialedCarrierCodes.add(creds.carrierCode);
            }
        }
        return userCredentialedCarrierCodes;
    }

    /**
     * @description Returns a list of carrier credentials wrappers for all available carriers (optionally filtered by carrier name).
     * @param carrierName (Optional) The carrier name to filter by (currently not used).
     * @return List of CarrierCredentialsWrapper objects for all available carriers.
     */
    @AuraEnabled
    public static List<CarrierCredentialsWrapper> getCarriersListForCredentialsByCarrierName(String carrierName){
        List<CarrierCredentialsWrapper> carriersWrapper = new List<CarrierCredentialsWrapper>();
        try{
            List<RI_LOBCarrier>  availableCarriers = RI_ProviderSelector.getAllAvailableCarriersForCarrierCredentialManagement();
            availableCarriers.sort();
            
            RI_QuotingCredsResponse allTheResponseForUserId = RI_QuotingCredsService.getAllQuotingCredForUserGETCall(UserInfo.getUserId());
            
            //Metadata that holds the carrier code and label for sub code.
            Map<String, Carrier_Credential_Management__mdt> carrierCredMetadata = Carrier_Credential_Management__mdt.getAll();
            
            Set<String> createdCarrierCodes = new Set<String>();
            for(RI_QuotingCredsResponse.QuotingCredential quotingCredential : allTheResponseForUserId.quotingCredentials){
                createdCarrierCodes.add(quotingCredential.carrierCode);
            }
            
            
            for(RI_LOBCarrier lobCarrier : availableCarriers){
                    CarrierCredentialsWrapper wrapper = new CarrierCredentialsWrapper();
                    wrapper.id = lobCarrier.carrierCode;
                    wrapper.imageurl = lobCarrier.carrierLogo;
                    wrapper.carriername = lobCarrier.carrierName;
                    wrapper.carriercode = lobCarrier.carrierCode;
                    wrapper.setlogin = createdCarrierCodes.contains(lobCarrier.carrierCode) ? false : true;
                    if(carrierCredMetadata != null && carrierCredMetadata.containsKey(lobCarrier.carrierCode)){
                        wrapper.subCodeLabel = 'Enter ' + carrierCredMetadata.get(lobCarrier.carrierCode).SubCode_Label__c;
                    }
                    carriersWrapper.add(wrapper);
            }
        }
        catch(Exception ex){
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException(ex.getMessage());
        }
        return carriersWrapper;
    }

    /**
     * @description Returns a map of credential fields for a given providerId for the current user.
     * @param providerId The carrier code (providerId) for which credentials should be retrieved.
     * @return Map with keys 'username' and 'agentProducerCode' and their values.
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, String> getCarriersCredentialByProviderId(String providerId){
        Map<String, String> resultMap = new Map<String, String>();
        try{
            Id userId = UserInfo.getUserId();	
            RI_QuotingCredsResponse response = RI_QuotingCredsService.makeGetSpecificCredsGETCall(userId, providerId);
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(response));
            List<Object> quotingCredentials = (List<Object>) responseMap.get('quotingCredentials');
            Map<String, Object> quotingCredentialsMap = (Map<String, Object>) quotingCredentials[0];
            resultMap.put('username', (String) quotingCredentialsMap.get('username'));
            resultMap.put('agentProducerCode', (String) quotingCredentialsMap.get('agentProducerCode'));
        }
        catch(Exception ex){
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException(ex.getMessage());
        }
        return resultMap;
    }
    
    /**
     * @description Returns all quoting credentials for a given user and carrier code.
     * @param userId The user Id.
     * @param carrierCode The carrier code (providerId).
     * @return List of QuotingCredential objects for the user and carrier.
     */
    public static List<RI_QuotingCredsResponse.QuotingCredential> getAllQuotingCredBasedOnUserIdAndCarrierCode(String userId, String carrierCode) {
        RI_QuotingCredsResponse allCredentialsForTheUser = RI_QuotingCredsService.getAllQuotingCredForUserGETCall(userId);
        
            List<RI_QuotingCredsResponse.QuotingCredential> filteredQuotingCredentialsBasedOnCarrierCode = new List<RI_QuotingCredsResponse.QuotingCredential>();
            //Filtering based on the providerId which is the carrierCode
            for(RI_QuotingCredsResponse.QuotingCredential qCred: allCredentialsForTheUser.quotingCredentials){
                if(qCred.carrierCode == carrierCode){
                    filteredQuotingCredentialsBasedOnCarrierCode.add(qCred);
                }
            }
        return filteredQuotingCredentialsBasedOnCarrierCode;
    }

    /**
     * @description Wrapper class for quoting credential details.
     */
    public class QuotingCredentialWrapper {
        /**
         * @description The unique identifier for the quoting credential.
         */
        @AuraEnabled public String id { get; set; }
        /**
         * @description The line of business (LOB) associated with the credential.
         */
        @AuraEnabled public String lob { get; set; }
        /**
         * @description The name of the carrier associated with the credential.
         */
        @AuraEnabled public String carrierName { get; set; }
        /**
         * @description The external identifier for the credential (if any).
         */
        @AuraEnabled public String externalId { get; set; }
    }
    
    /**
     * @description Wrapper class for carrier credential details.
     */
    public class CarrierCredentialsWrapper {
        /**
         * @description The unique identifier for the carrier credential.
         */
        @AuraEnabled public String id {get; set;}
        /**
         * @description The URL of the carrier's logo image.
         */
        @AuraEnabled public String imageurl {get; set;}
        /**
         * @description The name of the carrier.
         */
        @AuraEnabled public String carriername {get; set;}
        /**
         * @description Indicates whether login credentials need to be set for the carrier.
         */
        @AuraEnabled public Boolean setlogin {get; set;}
        /**
         * @description The code identifying the carrier.
         */
        @AuraEnabled public String carriercode {get; set;}
        /**
         * @description The label for the sub code required for the carrier (if any).
         */
        @AuraEnabled public String subCodeLabel {get; set;}
    }
}