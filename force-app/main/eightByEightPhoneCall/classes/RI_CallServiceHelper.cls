/**
 * @description
 * Service class for managing Salesforce records related to calls.
 *
 * @modifiers
 * - Suppresses PMD ApexCRUDViolation warnings due to direct SOQL queries
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CallServiceHelper {
    /**
     * @description
     * Creates a call interaction record in Salesforce after a successful call initiation.
     *
     * @param responseMap - Response from the 8x8 API containing interaction GUID
     * @param callRequest - The original call request object
     */
    public static void createCallInteraction(Map<String, Object> responseMap, RI_CallRequestDTO callRequest) {
        Call_Interaction__c callInteraction = new Call_Interaction__c(
            Call_Outcome__c = JSON.serialize(responseMap),
            Call_Source__c = callRequest.callSource,
            Call_Timestamp__c = System.now(),
            Caller__c = UserInfo.getUserId(),
            Caller_ID__c = callRequest.callerId,
            Customer_Account__c = callRequest.accountId,
            Customer_Phone__c = callRequest.contactNumber,
            Interaction_ID__c = (String) responseMap.get('interactionGuid'),
            Policy__c = callRequest.policyId,
            Queue_ID__c = callRequest.queueId,
            Related_Task__c = callRequest.taskId
        );

        try {
            insert callInteraction;
            Logger.info('Call Initiated Successfully for Policy ID: ' + callRequest.policyId);
            Logger.info('Call Interaction created with ID: ' + callInteraction.Id);
        } catch (Exception e) {
            // Continue even if interaction record creation fails, to avoid blocking the call
            Logger.error('Failed to create call interaction record: ' + e.getMessage());
        }
    }

    /**
     * @description
     * Updates the call status on the policy record based on the interaction outcome.
     *
     * @param policyId - ID of the Policy record
     * @param hasInteractionMade - Boolean indicating if the interaction was successful
     */
    public static void updateCallStatusOnPolicy(Id policyId, Boolean hasInteractionMade) {
        try {
            VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(
                Id = policyId,
                Risk_Review_Contact_Attempted__c = true,
                Risk_Review_Call_Outcome_Logged__c = hasInteractionMade ? 'Dialed' : null
            );

            update policyToUpdate;
            Logger.info('Call Status updated for Policy ID: ' + policyId);
        } catch (Exception e) {
            // Allow the call to complete even if policy update fails
            Logger.error('Failed to update risk review call status on policy: ' + e.getMessage());
        }
    }
}
