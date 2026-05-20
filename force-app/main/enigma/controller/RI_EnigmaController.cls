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
            throw toUserFacingException('getCredentials', e);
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
            throw toUserFacingException('saveCredential', e);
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
            throw toUserFacingException('editCredential', e);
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
            throw toUserFacingException('deleteCredential', e);
        }
    }

    /**
     * @description Surfaces a bare user-facing message (so the LWC banner shows just the helix
     *              reason / detail), while logging the verbose form server-side for diagnostics.
     */
    private static AuraHandledException toUserFacingException(String label, Exception e) {
        String userMsg = e == null || String.isBlank(e.getMessage())
            ? 'Something went wrong. Please try again.'
            : e.getMessage();
        String causeType = e == null ? 'null' : e.getTypeName();
        Logger.error('RI_EnigmaController.' + label + ' [' + causeType + ']: ' + userMsg);
        Logger.saveLog();
        AuraHandledException aex = new AuraHandledException(userMsg);
        aex.setMessage(userMsg);
        return aex;
    }
}