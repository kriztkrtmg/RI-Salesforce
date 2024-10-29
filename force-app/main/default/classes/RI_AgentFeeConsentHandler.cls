/**
 * Handler class for Notifying Agent Fee Consent Form operations.
 */
public with sharing class RI_AgentFeeConsentHandler {

    /**
     * Email template name for Agent Fee Consent Form.
     */
    public static final String AGENT_FEE_CONSENT_FORM_EMAIL_TEMPLATE_NAME = 'Agent_Fee_Consent_Form_A';

    /**
     * Sends the Agent Fee Consent Form to the policy holder.
     * 
     * @param recordId The ID of the policy record.
     * @return A success message if the email is sent successfully.
     */
    @AuraEnabled
    public static String sendConsentForm(Id recordId) {
        validateRecordId(recordId);

        try {
            VRNA__Policy__c policy = getPolicy(recordId);
            Id contactId = getValidatedContactId(recordId);
            String fromAddress = policy.VRNA__Primary_Producer__r.Email;
            Id templateId = getAgentFeeConsentFormEmailTemplate();

            if(String.isEmpty(fromAddress)){
                throw new AuraHandledException('Please ensure Primary Producer email address is set.');
            }
            if(templateId == null){
                throw new AuraHandledException('We cannot send the email right now due to a missing email template. Our team will resolve this issue. Thank you for your patience.');
            }

            RI_EmailController.sendEmail(
                null, 
                fromAddress, 
                null, 
                null, 
                null, 
                null, 
                null, 
                String.valueOf(templateId), 
                policy.Id, 
                contactId
            );

            return 'Consent Fee is sent successfully';
        } catch (Exception e) {
            if (e instanceof AuraHandledException) {
                throw e;
            }
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Validates the record ID.
     * 
     * @param recordId The ID of the policy record.
     */
    private static void validateRecordId(Id recordId) {
        if (String.isBlank(recordId)) {
            throw new AuraHandledException('Policy Id is needed for sending Agent Fee Consent Fee');
        }
    }

/**
 * Retrieves and validates the contact ID for the given policy record.
 * 
 * @param recordId The ID of the policy record
 * @return The validated contact ID
 * @throws AuraHandledException if no contacts are found or if multiple contacts exist
 */
private static Id getValidatedContactId(Id recordId) {
    try {
        List<Contact> contacts = RI_EmailController.getContactsForRecord(recordId);
        
        // Check if contacts exist
        if (contacts == null || contacts.isEmpty()) {
            throw new AuraHandledException('No contacts found for this policy. Please ensure there is at least one contact associated with an email address.');
        }
        
        Contact contact = contacts[0];
        // Validate that the contact has an ID
        if (contact == null || contact.Email == null) {
            throw new AuraHandledException('Please ensure there is at least one contact associated with an email address.');
        }
        
        return contacts[0].Id;
        
    } catch (Exception e) {
        if (e instanceof AuraHandledException) {
            throw e;
        }
        throw new AuraHandledException('Error retrieving contact information: ' + e.getMessage());
    }
}

    /**
     * Retrieves the policy record by ID.
     * 
     * @param recordId The ID of the policy record.
     * @return The policy record.
     */
    private static VRNA__Policy__c getPolicy(Id recordId) {
        try{
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Primary_Producer__r.Email
                FROM VRNA__Policy__c
                WHERE Id =:recordId
                LIMIT 1
            ];
            if (policy == null) {
                throw new AuraHandledException('Policy not found');
            }
            return policy;
        }catch(Exception e){
            throw new AuraHandledException('Policy not found');
        }
    }

    /**
     * Retrieves the ID of the Agent Fee Consent Form email template.
     * 
     * @return The ID of the email template.
     */
    public static Id getAgentFeeConsentFormEmailTemplate() {
        try {
            EmailTemplate emailTemplate = [
                SELECT Id
                FROM EmailTemplate
                WHERE DeveloperName = :AGENT_FEE_CONSENT_FORM_EMAIL_TEMPLATE_NAME
                LIMIT 1
            ];
            return emailTemplate.Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Updates the Agent Fee for a given Policy record.
     *
     * @param recordId The ID of the Policy record to be updated.
     * @param agentFee The new Agent Fee value to be set. Must be a non-zero integer.
     * @return A success message indicating that the Agent Fee has been patched.
     * @throws AuraHandledException if the record ID is null, the agent fee is zero, or if an error occurs during the update.
     */
    @AuraEnabled
    public static String patchAgentFee(Id recordId, Decimal agentFee) {
        // Validate input parameters
        if (recordId != null && agentFee != null && agentFee != 0) {
            // Query the Policy record to update
            VRNA__Policy__c policy = [
                SELECT Id, Agent_Fee__c
                FROM VRNA__Policy__c
                WHERE Id = :recordId
                LIMIT 1
            ];

            if(agentFee != policy.Agent_Fee__c){
                // Update the Agent Fee field with the new value
                policy.Agent_Fee__c = agentFee;

                try {
                    // Perform the update operation
                    update policy;
                    return 'Agent Fee is patched';
                } catch (DmlException e) {
                    System.debug('Error updating record: ' + e.getMessage());
                    throw new AuraHandledException(e.getMessage());
                }
            }else{
                return 'No need to patch Agent Fee';
            }
            
        } else {
            System.debug('Record ID or new Agent Fee is null or zero.');
            throw new AuraHandledException('Policy ID or new Agent Fee is null or zero.');
        }
    }
}