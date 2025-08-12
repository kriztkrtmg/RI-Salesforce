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
     * @description Saves multiple credential payloads.
     * @param payloads List of credential payloads to save.
     */
    @AuraEnabled
    public static void saveMultiCredentials(List<RI_EnigmaCredentialPayload> payloads) {
        try {
            ENIGMA_SERVICE.saveMultiCredentials(payloads);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.saveMultiCredentials: Error saving multi-credentials: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error saving multi-credentials: ' + e.getMessage());
        }
    }

    /**
     * @description Edits multiple credential payloads.
     * @param payloads List of credential payloads to edit.
     */
    @AuraEnabled
    public static void editMultiCredentials(List<RI_EnigmaCredentialPayload> payloads) {
        try {
            ENIGMA_SERVICE.editMultiCredentials(payloads);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.editMultiCredentials: Error editing multi-credentials: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error editing multi-credentials: ' + e.getMessage());
        }
    }
    
    /**
     * @description Deletes credentials by record ID.
     * @param recordIds The record IDs to delete.
     */
    @AuraEnabled
    public static void deleteCredentials(List<String> recordIds) {
        try {
            ENIGMA_SERVICE.deleteCredentials(recordIds);
        } catch (Exception e) {
            Logger.error('RI_EnigmaController.deleteCredentials: Error deleting credentials: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Error deleting credentials: ' + e.getMessage());
        }
    }
}