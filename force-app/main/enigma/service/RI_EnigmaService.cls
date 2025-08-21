/**
 * @description       : This interface is used to define the methods for the RI_EnigmaService.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-24-2025
 **/
public interface RI_EnigmaService {
    /**
     * @description Gets all rater enabled carriers for an agent.
     * @param agentId The agent ID.
     * @return List<RI_EnigmaRaterEnabledCarrier> List of rater enabled carriers.
     */
    List<RI_EnigmaRaterEnabledCarrier> getRaterEnabledCarriers(Id agentId);


    /**
     * @description Gets all carriers for an agent.
     * @param agentId The agent ID.
     * @param filter The filter criteria.
     * @return List<RI_EnigmaRaterEnabledCarrier> List of carriers.
     */
    List<RI_EnigmaRaterEnabledCarrier> getCarriers(Id agentId, RI_CarrierAttributeFilter filter);

    /**
     * @description Gets credentials for an agent and carrier code.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return List<RI_EnigmaCredentialPayload> List of credential payloads.
     */
    List<RI_EnigmaCredentialPayload> getCredentials(Id agentId, String carrierCode);

    /**
     * @description Gets dynamic labels for a carrier code.
     * @param carrierCode The carrier code.
     * @return RI_EnigmaDynamicLabel Dynamic label information.
     */
    List<RI_EnigmaDynamicLabel> getLabels(String carrierCode);

    /**
     * @description Saves a credential payload.
     * @param payload The credential payload to save.
     */
    void saveCredential(RI_EnigmaCredentialPayload payload);

    /**
     * @description Edits a credential payload.
     * @param payload The credential payload to edit.
     */
    void editCredential(RI_EnigmaCredentialPayload payload);

    /**
     * @description Deletes a credential by record ID.
     * @param recordId The record ID to delete.
     * @throws AuraHandledException if the credential is default.
     * @throws AuraHandledException if the record ID is null/empty.
     */
    void deleteCredential(String recordId);

    /**
     * @description Gets credentials for third party integration.
     * @param requestPayload The request payload containing filter criteria.
     * @return RI_EnigmaResponsePayload List of credential payloads.
     */
    RI_EnigmaResponsePayload getThirdPartyCredentials(RI_EnigmaRequestPayload requestPayload);


    /**
     * @description Gets carrier codes that already have credentials based on the request payload filters.
     * @param requestQuery The request query containing filter criteria.
     * @return Set<String> Set of carrier codes that have existing credentials.
     */
    Set<String> getCarrierCodesThatHaveCredentials(RI_EnigmaRequestPayload requestQuery);


    /**
     * @description Checks if a credential exists for a state and LOB.
     * @param payload The credential payload to check.
     * @return Boolean True if a credential exists for the state and LOB, false otherwise.
     */
    Boolean credentialExistsForStateAndLob(RI_EnigmaCredentialPayload payload);

    /**
     * @description Checks if a default credential exists for a carrier.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return Boolean True if a default credential exists for the carrier, false otherwise.
     */
    Boolean hasDefaultCredential(String agentId, String carrierCode);

} 