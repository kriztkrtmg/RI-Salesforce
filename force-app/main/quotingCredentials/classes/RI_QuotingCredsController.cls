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

            // Grab the current User for UserId and to query out user details
            String userId = UserInfo.getUserId();
            User agentUser = RI_UserHelper.getUserById(userId);
            String providerId,
                username,
                password,
                agentProducerCode;
            
            Set<String> productCodes = new Set<String>{
              	'HOME',
                'AUTO'
            };

            Map<String, String> credentialMappings = (Map<String, String>) JSON.deserialize(credsRequest, Map<String, String>.class);
            if (credentialMappings.containsKey('providerId')) {
                providerId = credentialMappings.get('providerId');
            }
            if (credentialMappings.containsKey('username')) {
                username = credentialMappings.get('username');
            }
            if (credentialMappings.containsKey('password')) {
                password = credentialMappings.get('password');
            }
            if (credentialMappings.containsKey('agentProducerCode')) {
                agentProducerCode = credentialMappings.get('agentProducerCode');
            }
            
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
            String providerId,
                username,
                password,
                agentProducerCode;

            Map<String, String> credentialMappings = (Map<String, String>) JSON.deserialize(editRequest, Map<String, String>.class);
            
            if (credentialMappings.containsKey('providerId')) {
                providerId = credentialMappings.get('providerId');
            }
            if (credentialMappings.containsKey('username')) {
                username = credentialMappings.get('username');
            }
            if (credentialMappings.containsKey('password')) {
                password = credentialMappings.get('password');
            }
            if (credentialMappings.containsKey('agentProducerCode')) {
                agentProducerCode = credentialMappings.get('agentProducerCode');
            }
            
            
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
            System.debug('the exception is : ' + ex.getMessage());
            Logger.error(ex.getMessage(), ex);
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
        System.debug(LoggingLevel.ERROR, '>>>>>> RI_QuotingCredsController.getCarriersForQuoting CALLED with lobType: ' + lobType + ', stateCode: ' + stateCode);
        System.debug(LoggingLevel.ERROR, '>>>>>> Method execution started');
        
        List<CarrierCredentialsWrapper> carriersWrapper = new List<CarrierCredentialsWrapper>();
        try{
            Logger.debug('@@Starting getCarriersForQuoting with lobType: ' + lobType + ', stateCode: ' + stateCode);
            System.debug('@@Starting getCarriersForQuoting with lobType: ' + lobType + ', stateCode: ' + stateCode);
            
            // Convert policy type to LOB code using the mapping from RI_RNQ_Config
            String lobCode = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(lobType);
            if (String.isBlank(lobCode)) {
                System.debug('@@Unsupported policy type: ' + lobType);
                throw new AuraHandledException('Unsupported policy type: ' + lobType);
            }
            Logger.debug('@@Converted lobType to lobCode: ' + lobCode);
            System.debug('@@Converted lobType to lobCode: ' + lobCode);
            
            List<RI_LOBCarrier>  availableCarriers;
            try {
                availableCarriers = RI_ProviderSelector.getEligibleCarriersForQuoting(lobCode, stateCode);
                availableCarriers.sort();
                Logger.debug('@@availableCarriers count: ' + availableCarriers.size());
                Logger.debug('@@availableCarriers: ' + JSON.serialize(availableCarriers));
                System.debug('@@availableCarriers: ' + JSON.serialize(availableCarriers));
            } catch (Exception ex) {
                Logger.error('Error getting eligible carriers: ' + ex.getMessage(), ex);
                System.debug('@@Error getting eligible carriers: ' + ex.getMessage());
                throw new AuraHandledException('Error getting eligible carriers: ' + ex.getMessage());
            }

            String userId = UserInfo.getUserId();
            List<String> carrierCodes = new List<String>();
            for (RI_LOBCarrier lobCarrier : availableCarriers) {
                carrierCodes.add(lobCarrier.carrierCode);                
            }
            String carrierCodesString = String.join(carrierCodes, ',');
            Logger.debug('@@carrierCodesString: ' + carrierCodesString);    
            System.debug('@@carrierCodesString: ' + carrierCodesString);
            
            RI_QuotingCredsResponse userCredentials;
            try {
                userCredentials = RI_QuotingCredsService.makeGetSpecificCredsGETCall(userId, carrierCodesString, lobCode);
                Logger.debug('@@userCredentials: ' + JSON.serialize(userCredentials));
                System.debug('@@userCredentials: ' + JSON.serialize(userCredentials));
            } catch (Exception ex) {
                Logger.error('Error getting user credentials: ' + ex.getMessage(), ex);
                System.debug('@@Error getting user credentials: ' + ex.getMessage());
                // Continue with empty credentials instead of failing completely
                userCredentials = new RI_QuotingCredsResponse();
                userCredentials.quotingCredentials = new List<RI_QuotingCredsResponse.QuotingCredential>();
            }
            
            //Metadata that holds the carrier code and label for sub code.
            Map<String, Carrier_Credential_Management__mdt> carrierCredMetadata = Carrier_Credential_Management__mdt.getAll();
            
            Set<String> createdCarrierCodes = new Set<String>();
            if (userCredentials != null && userCredentials.quotingCredentials != null) {
                for(RI_QuotingCredsResponse.QuotingCredential quotingCredential : userCredentials.quotingCredentials){
                    createdCarrierCodes.add(quotingCredential.carrierCode);
                }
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
            Logger.debug('@@carriersWrapper: ' + JSON.serialize(carriersWrapper));
            System.debug('@@carriersWrapper: ' + JSON.serialize(carriersWrapper));
            return carriersWrapper;     
        }
        catch(Exception ex){            
            Logger.error('Error in getCarriersForQuoting: ' + ex.getMessage(), ex);
            Logger.error('Stack trace: ' + ex.getStackTraceString());
            System.debug('@@Error in getCarriersForQuoting: ' + ex.getMessage());
            System.debug('@@Stack trace: ' + ex.getStackTraceString());
            Logger.saveLog();
            throw new AuraHandledException('Error getting carriers for quoting: ' + ex.getMessage());
        }      
        finally{
            Logger.saveLog();
        }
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
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String lob { get; set; }
        @AuraEnabled public String carrierName { get; set; }
        @AuraEnabled public String externalId { get; set; }
    }
    
    /**
     * @description Wrapper class for carrier credential details.
     */
    public class CarrierCredentialsWrapper {
        @AuraEnabled public String id {get; set;}
        @AuraEnabled public String imageurl {get; set;}
        @AuraEnabled public String carriername {get; set;}
        @AuraEnabled public Boolean setlogin {get; set;}
        @AuraEnabled public String carriercode {get; set;}
        @AuraEnabled public String subCodeLabel {get; set;}
    }
}