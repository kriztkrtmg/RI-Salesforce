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
            String fromAddress = getFromAddress(policy);
            Id templateId = getAgentFeeConsentFormEmailTemplate();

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

            return 'Consent Form is sent successfully';
        } catch (Exception e) {
            Logger.error('Error during sending Agent fee consent form: ' + e);
            Logger.saveLog();
            if (e instanceof AuraHandledException) {
                throw e;
            }
            throw createAuraHandledException(
                'Sorry, we couldn\'t send the consent form at this time due to a technical issue. Our team has been notified and will fix this shortly. Please try again later.'
            );
        }
    }

    /**
     * Determines the appropriate 'From' email address based on the Policy record type.
     *
     * @param policy The Policy record containing Record Type and related email information
     * @return String The email address to be used as the 'From' address
     * @throws AuraHandledException if policy is null, record type is invalid, or required email is missing
     */
    private static String getFromAddress(VRNA__Policy__c policy) {
        // Validate if policy record exists
        if (policy == null) {
            throw createAuraHandledException('Policy record cannot be null.');
        }

        // Validate if Record Type exists
        if (policy.RecordType == null || String.isBlank(policy.RecordType.DeveloperName)) {
            throw createAuraHandledException('Policy Record Type is missing or invalid.');
        }

        // Convert to lowercase once for efficiency
        String recordTypeName = policy.RecordType.DeveloperName.toLowerCase();

        // Check for Remarket Record Type
        if (recordTypeName.contains('remarket')) {
            if (policy.VRNA__Account_Manager__r == null || String.isBlank(policy.VRNA__Account_Manager__r.Email)) {
                throw createAuraHandledException('Account Manager email is required for Remarket policies.');
            }
            return policy.VRNA__Account_Manager__r.Email;
        }
        // Check for Prospective Record Type
        else if (recordTypeName.contains('prospective')) {
            if (policy.VRNA__Primary_Producer__r == null || String.isBlank(policy.VRNA__Primary_Producer__r.Email)) {
                throw createAuraHandledException('Primary Producer email is required for Prospective policies.');
            }
            return policy.VRNA__Primary_Producer__r.Email;
        }
        // Invalid Record Type
        else {
            throw createAuraHandledException(
                'The mail can only be sent for Remarket and Prospective record type policies.'
            );
        }
    }

    /**
     * Validates the record ID.
     *
     * @param recordId The ID of the policy record.
     */
    private static void validateRecordId(Id recordId) {
        if (String.isBlank(recordId)) {
            throw createAuraHandledException('Policy Id is needed for sending Agent Fee Consent Fee');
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
            // Contacts are ordered by IsPrimaryContact__c DESC, so first contact is primary if exists
            List<Contact> contacts = RI_EmailController.getContactsForRecord(recordId);

            // Check if contacts exist
            if (contacts == null || contacts.isEmpty()) {
                throw createAuraHandledException(
                    'No contacts found for this policy. Please ensure there is at least one contact associated with an email address.'
                );
            }

            Contact selectedContact = contacts[0];

            // Validate that the contact has an email
            if (selectedContact == null || selectedContact.Email == null) {
                throw createAuraHandledException(
                    'Please ensure there is at least one contact associated with an email address.'
                );
            }

            return selectedContact.Id;
        } catch (Exception e) {
            Logger.error('Error while getting contact to send Agent fee consent form: ' + e);
            Logger.saveLog();
            if (e instanceof AuraHandledException) {
                throw e;
            }
            throw createAuraHandledException('Error retrieving contact information: ' + e.getMessage());
        }
    }

    /**
     * Retrieves the policy record by ID.
     *
     * @param recordId The ID of the policy record.
     * @return The policy record.
     */
    private static VRNA__Policy__c getPolicy(Id recordId) {
        try {
            VRNA__Policy__c policy = [
                SELECT
                    Id,
                    VRNA__Primary_Producer__r.Email,
                    VRNA__Account_Manager__r.Email,
                    VRNA__Custom_Fee_2__c,
                    RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            if (policy == null) {
                throw createAuraHandledException('Policy not found');
            }
            return policy;
        } catch (Exception e) {
            throw createAuraHandledException('Policy not found');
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
            Logger.error('Error during sending Agent fee consent form: ' + e);
            Logger.saveLog();
            throw createAuraHandledException(
                'Sorry, we couldn\'t send the consent form at this time due to a technical issue. Our team has been notified and will fix this shortly. Please try again later.'
            );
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
            VRNA__Policy__c policy = getPolicy(recordId);

            if (agentFee != policy.VRNA__Custom_Fee_2__c) {
                // Update the Agent Fee field with the new value
                policy.VRNA__Custom_Fee_2__c = agentFee;

                try {
                    // Perform the update operation
                    update policy;
                    return 'Agent Fee is patched';
                } catch (DmlException e) {
                    Logger.error('Error updating record: ' + e.getMessage());
                    Logger.saveLog();
                    throw createAuraHandledException('Agent Fee value could not be patched.');
                }
            } else {
                return 'No need to patch Agent Fee';
            }
        } else {
            System.debug('Record ID or new Agent Fee is null or zero.');
            throw createAuraHandledException('Policy ID or new Agent Fee is null or zero.');
        }
    }
    /**
     * Creates an AuraHandledException with a custom error message.
     *
     * @param message The error message to be displayed.
     * @return AuraHandledException with the provided message.
     */
    public static AuraHandledException createAuraHandledException(String message) {
        if (String.isBlank(message)) {
            message = 'An unexpected error occurred.';
        }

        AuraHandledException auraEx = new AuraHandledException(message);
        auraEx.setMessage(message);
        return auraEx;
    }
}
