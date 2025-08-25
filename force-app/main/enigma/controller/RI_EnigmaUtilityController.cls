/**
 * @description       : Controller class for Enigma utility functionality.
 *                      Provides public methods for accessing Enigma utility services.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 08-20-2025
 **/
public with sharing class RI_EnigmaUtilityController {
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
            Logger.error(
                'RI_EnigmaController.getRaterEnabledCarriers: Error retrieving rater enabled carriers: ' +
                e.getMessage()
            );
            Logger.saveLog();
            throw new AuraHandledException('Error retrieving rater enabled carriers: ' + e.getMessage());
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
     * @description Checks if a credential exists for a state and LOB.
     * @param payload The credential payload to check.
     * @return Boolean True if a credential exists for the state and LOB, false otherwise.
     */
    @AuraEnabled
    public static Boolean credentialExistsForStateAndLob(RI_EnigmaCredentialPayload payload) {
        try {
            return ENIGMA_SERVICE.credentialExistsForStateAndLob(payload);
        } catch (Exception e) {
            Logger.error(
                'RI_EnigmaController.credentialExistsForStateAndLob: Error checking if credential exists for state and LOB: ' +
                e.getMessage()
            );
            Logger.saveLog();
            throw new AuraHandledException('Error checking if credential exists for state and LOB: ' + e.getMessage());
        }
    }

    /**
     * @description Checks if a default credential exists for the agent and its specific carrier.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code of specific carrier.
     * @return Boolean True if a default credential exists for the carrier, false otherwise.
     */
    @AuraEnabled(cacheable=true)
    public static Boolean hasDefaultCredential(String agentId, String carrierCode) {
        try {
            return ENIGMA_SERVICE.hasDefaultCredential(agentId, carrierCode);
        } catch (Exception e) {
            Logger.error(
                'RI_EnigmaController.hasDefaultCredential: Error checking if default credential exists for agent and carrier: ' +
                e.getMessage()
            );
            Logger.saveLog();
            throw new AuraHandledException(
                'Error checking if default credential exists for agent and carrier: ' + e.getMessage()
            );
        }
    }
}
