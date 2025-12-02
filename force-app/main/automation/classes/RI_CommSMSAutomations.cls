/**
 * @description Handler class for SMS Automation operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommSMSAutomations {
    /**
     * @description Updates SMS automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     * @date 2025
     */
    public static void updateSMSAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            if (!Schema.sObjectType.SMS_Automation__c.isAccessible()) {
                return;
            }

            // Get existing SMS automation records
            List<SMS_Automation__c> existingSMS = [
                SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c
                FROM SMS_Automation__c
                WHERE Communication_Automation__c = :automationId
            ];

            processSMSAutomationLogic(existingSMS, automationData, automationId);
        } catch (Exception e) {
            Logger.error('Error updating SMS automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Processes the SMS automation logic (update existing or create new)
     * @param existingSMS List of existing SMS automation records
     * @param automationData The automation data
     * @param automationId The automation ID
     * @date 2025
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void processSMSAutomationLogic(
        List<SMS_Automation__c> existingSMS,
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId
    ) {
        List<SObject> smsRecords = new List<SObject>();

        if (!existingSMS.isEmpty() && automationData.enableSMS && String.isNotBlank(automationData.smsTemplate)) {
            SMS_Automation__c existingSMSRecord = existingSMS[0];
            RI_CommAutoRelatedRecordHandler.updateSMSAutomationFields(existingSMSRecord, automationData);
            update existingSMSRecord;
        } else if (existingSMS.isEmpty() && automationData.enableSMS && String.isNotBlank(automationData.smsTemplate)) {
            RI_CommAutoRelatedRecordHandler.createSMSAutomation(automationData, automationId, smsRecords);
        }
        deleteSMSAutomations(existingSMS, automationData.enableSMS);
        if (!smsRecords.isEmpty()) {
            insert smsRecords;
        }
    }
    /**
     * @description Deletes the SMS automation if the enableSMS flag is false
     * @param existingSMS List of existing SMS automation records
     * @param enableSMS The enableSMS flag
     * @date 2025
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void deleteSMSAutomations(List<SMS_Automation__c> existingSMS, Boolean enableSMS) {
        if (!existingSMS.isEmpty() && !enableSMS && Schema.sObjectType.SMS_Automation__c.isDeletable()) {
            delete existingSMS;
        }
    }
}
