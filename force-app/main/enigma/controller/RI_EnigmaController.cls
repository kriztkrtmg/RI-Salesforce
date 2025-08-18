/**
 * @description       : Controller class for Enigma functionality.
 *                      Provides public methods for accessing Enigma services.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-07-2025
 **/
public with sharing class RI_EnigmaController {
    
    private static final RI_EnigmaService ENIGMA_SERVICE = new RI_EnigmaServiceImpl();
    
    /**
     * @description Gets all rater enabled carriers for an agent.
     * @param agentId The agent ID.
     * @return List<RI_EnigmaRaterEnabledCarrier> List of rater enabled carriers.
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_EnigmaRaterEnabledCarrier> getRaterEnabledCarriers(Id agentId) {
        try {
            return ENIGMA_SERVICE.getRaterEnabledCarriers(agentId);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.getRaterEnabledCarriers: Error retrieving rater enabled carriers: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error retrieving rater enabled carriers: ' + e.getMessage());
        }
    }
    
    /**
     * @description Gets credentials for an agent and carrier code.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return List<RI_EnigmaCredentialPayload> List of credential payloads.
     */
    @AuraEnabled
    public static List<RI_EnigmaCredentialPayload> getCredentials(Id agentId, String carrierCode) {
        try {
            return ENIGMA_SERVICE.getCredentials(agentId, carrierCode);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.getCredentials: Error retrieving credentials: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error retrieving credentials: ' + e.getMessage());
        }
    }
    
    /**
     * @description Gets dynamic labels for a carrier code.
     * @param carrierCode The carrier code.
     * @return List<RI_EnigmaDynamicLabel> Dynamic label information.
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_EnigmaDynamicLabel> getLabels(String carrierCode) {
        try {
            return ENIGMA_SERVICE.getLabels(carrierCode);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.getLabels: Error retrieving labels: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error retrieving labels: ' + e.getMessage());
        }
    }

    /**
     * @description Saves a credential payload.
     * @param payload The credential payload to save.
     */
    @AuraEnabled
    public static void saveCredential(RI_EnigmaCredentialPayload payload) {
        try {
            ENIGMA_SERVICE.saveCredential(payload);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.saveCredential: Error saving credential: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error saving credential: ' + e.getMessage());
        }
    }


    /**
     * @description Edits a credential payload.
     * @param payload The credential payload to edit.
     */
    @AuraEnabled
    public static void editCredential(RI_EnigmaCredentialPayload payload) {
        try {
            ENIGMA_SERVICE.editCredential(payload);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.editCredential: Error editing credential: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error editing credential: ' + e.getMessage());
        }
    }
    
    /**
     * @description Deletes a credential by record ID.
     * @param recordId The record ID to delete.
     */
    @AuraEnabled
    public static void deleteCredential(String recordId) {
        try {
            ENIGMA_SERVICE.deleteCredential(recordId);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.deleteCredential: Error deleting credential: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error deleting credential: ' + e.getMessage());
        }
    }

    /**
     * @description Checks if a credential exists for a state and LOB.
     * @param payload The credential payload to check.
     * @return Boolean True if a credential exists for the state and LOB, false otherwise.
     */
    @AuraEnabled
    public static Boolean credentialExistsForStateAndLob(RI_EnigmaCredentialPayload payload) {
        try {
            return ENIGMA_SERVICE.credentialExistsForStateAndLob(payload);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.credentialExistsForStateAndLob: Error checking if credential exists for state and LOB: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error checking if credential exists for state and LOB: ' + e.getMessage());
        }
    }
}