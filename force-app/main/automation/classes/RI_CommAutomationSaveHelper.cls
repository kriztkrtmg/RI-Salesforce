/**
 * @description Helper class for Communication Automation saving operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationSaveHelper {
    /**
     * @description Saves a communication automation with its related configurations
     * @param automationData The automation configuration data
     * @return String The ID of the created automation
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static String saveAutomation(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        try {
            // Validate input
            RI_CommAutomationSaveUtil.validateSaveInput(automationData);

            // Create the main automation record
            Communication_Automation__c automation = RI_CommAutomationSaveUtil.createAutomationRecord(automationData);

            // Anchor the catch-up window baseline on create — first daily fire will use this as the lookback baseline.
            // Mirror touch-points: RI_CommAutomationScheduler.finish (every fire) and RI_CommAutomationLifecycleHelper.startAutomation (restart).
            automation.Catchup_Baseline_Time__c = DateTime.now();

            // Insert the automation
            insert automation;

            // Subscribe owner + target producers + active members of target agencies.
            // See RI_CommAutomationSaveUtil.syncAutomationSubscribers for semantics.
            RI_CommAutomationSaveUtil.syncAutomationSubscribers(
                automation.Id,
                automation.OwnerId,
                automationData.targetAgencies,
                automationData.targetProducers
            );

            // Create and insert related automation records
            List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
                automation.Id,
                automationData
            );
            RI_CommAutomationRelatedRecordsHelper.insertRelatedRecords(relatedRecords);

            // Schedule the automation if it's active and not on-demand
            String jobId = RI_CommAutomationSaveUtil.scheduleAutomationIfActive(automation, automationData);

            if (String.isBlank(jobId)) {
                return automation.Id;
            }

            automation.Job_Id__c = jobId;
            update automation;

            return automation.Id;
        } catch (AuraHandledException e) {
            // Re-throw AuraHandledException as-is to preserve the original message
            Logger.error('Caught AuraHandledException: ' + e.getMessage(), e);
            Logger.saveLog();
            throw e;
        } catch (Exception e) {
            Logger.error('Error saving automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error saving automation: ' + e.getMessage());
        }
    }

    /**
     * @description Updates an existing communication automation with its related configurations
     * @param automationId The ID of the automation to update
     * @param automationData The automation configuration data
     * @return String The ID of the updated automation
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static String updateAutomation(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            // Validate input
            RI_CommAutomationSaveUtil.validateUpdateInput(automationId, automationData);

            // Get the existing automation
            Communication_Automation__c existingAutomation = RI_CommAutomationSaveUtil.loadExistingAutomation(
                automationId
            );

            // Validate execution time for Daily frequency
            RI_CommAutomationSaveUtil.validateExecutionTime(automationData);

            // Update the automation
            RI_CommAutomationSaveUtil.updateAutomationFields(existingAutomation, automationData);

            // Update the automation record
            update existingAutomation;

            // Ensure owner has an active user-activation when the automation itself is active.
            // This keeps scheduler/user filters in sync when the owner turns automation back on via edit.
            if (existingAutomation.Is_Active__c) {
                // Re-sync subscribers on every active edit. Idempotent (wipe + recreate).
                RI_CommAutomationSaveUtil.syncAutomationSubscribers(
                    existingAutomation.Id,
                    existingAutomation.OwnerId,
                    automationData.targetAgencies,
                    automationData.targetProducers
                );
            }

            // Handle scheduling changes
            RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(existingAutomation, automationData);

            // Update related automation records
            RI_CommunicationAutomationDataHelper.updateRelatedAutomations(automationId, automationData);

            return existingAutomation.Id;
        } catch (AuraHandledException e) {
            Logger.error('Caught AuraHandledException during update: ' + e.getMessage(), e);
            Logger.saveLog();
            throw e;
        } catch (Exception e) {
            Logger.error('Error updating automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error updating automation: ' + e.getMessage());
        }
    }
}
