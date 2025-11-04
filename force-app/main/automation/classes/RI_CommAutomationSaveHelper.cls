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
            Logger.info('=== SAVING AUTOMATION ===');
            Logger.info('Automation Name: ' + automationData.automationName);
            Logger.info('Schedule Frequency: ' + automationData.scheduleFrequency);
            Logger.info('Is Active (from data): ' + automationData.isActive);

            // Validate input
            validateSaveInput(automationData);

            // Create the main automation record
            Communication_Automation__c automation = createAutomationRecord(automationData);

            // Insert the automation
            insert automation;

            // Schedule the automation if it's active and not on-demand
            scheduleAutomationIfActive(automation, automationData);

            // Create and insert related automation records
            List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
                automation.Id,
                automationData
            );
            RI_CommAutomationRelatedRecordsHelper.insertRelatedRecords(relatedRecords);

            Logger.info('=== END SAVING AUTOMATION ===');
            Logger.saveLog();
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
     * @description Validates input data for saving automation
     * @param automationData The automation configuration data
     */
    private static void validateSaveInput(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        if (
            automationData == null ||
            String.isBlank(automationData.automationName) ||
            String.isBlank(automationData.targetObject) ||
            String.isBlank(automationData.lifecycleStage) ||
            String.isBlank(automationData.scheduleFrequency) ||
            String.isBlank(automationData.executionTime) ||
            !Schema.sObjectType.Communication_Automation__c.isCreateable()
        ) {
            throw new AuraHandledException('Failed to save automation.');
        }
    }

    /**
     * @description Creates the main automation record
     * @param automationData The automation configuration data
     * @return Communication_Automation__c The created automation record
     */
    private static Communication_Automation__c createAutomationRecord(
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        DateTime parsedExecutionTime = parseExecutionTime(automationData);

        return new Communication_Automation__c(
            Name = automationData.automationName,
            Target_Object__c = automationData.targetObject,
            Lifecycle_Stage__c = automationData.lifecycleStage,
            Schedule_Frequency__c = automationData.scheduleFrequency,
            Execution_Time__c = parsedExecutionTime,
            Next_Execution_Time__c = parsedExecutionTime,
            Is_Active__c = automationData.isActive != null ? Boolean.valueOf(automationData.isActive) : false,
            Description__c = automationData.description,
            Where_Clause__c = automationData.whereClause
        );
    }

    /**
     * @description Parses the execution time based on schedule frequency
     * @param automationData The automation configuration data
     * @return DateTime The parsed execution time
     */
    private static DateTime parseExecutionTime(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        if (automationData.scheduleFrequency == 'Daily') {
            return RI_CommunicationAutomationUtils.parseDateTime(automationData.executionTime);
        } else {
            return DateTime.now();
        }
    }

    /**
     * @description Schedules the automation if it's active
     * @param automation The automation record
     * @param automationData The automation configuration data
     */
    private static void scheduleAutomationIfActive(
        Communication_Automation__c automation,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        if (automation.Is_Active__c) {
            try {
                Logger.info(
                    'SaveHelper.scheduleAutomationIfActive - ' +
                        automation.Name +
                        ' (ID: ' +
                        automation.Id +
                        ', Active: ' +
                        automation.Is_Active__c +
                        ', Frequency: ' +
                        automationData.scheduleFrequency +
                        ')'
                );
                RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);
            } catch (Exception e) {
                Logger.error('SaveHelper.scheduleAutomationIfActive - Error: ' + e.getMessage(), e);
                if (automationData.scheduleFrequency == 'Once') {
                    Logger.info(
                        'SaveHelper.scheduleAutomationIfActive - "Once" automation scheduling failed (may be expected for past times)'
                    );
                }
            }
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
            Logger.info('=== UPDATING AUTOMATION ===');
            Logger.info('Automation ID: ' + automationId);
            Logger.info('Automation Name: ' + automationData.automationName);
            Logger.info('Schedule Frequency: ' + automationData.scheduleFrequency);
            Logger.info('Is Active (from data): ' + automationData.isActive);

            // Validate input
            validateUpdateInput(automationId, automationData);

            // Get the existing automation
            Communication_Automation__c existingAutomation = loadExistingAutomation(automationId);

            // Validate execution time for Daily frequency
            validateExecutionTime(automationData);

            // Update the automation
            updateAutomationFields(existingAutomation, automationData);

            // Update the automation record
            update existingAutomation;

            // Handle scheduling changes
            RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(existingAutomation, automationData);

            // Update related automation records
            RI_CommunicationAutomationDataHelper.updateRelatedAutomations(automationId, automationData);

            Logger.info('=== END UPDATING AUTOMATION ===');
            Logger.saveLog();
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

    /**
     * @description Validates input data for updating automation
     * @param automationId The automation ID
     * @param automationData The automation configuration data
     */
    private static void validateUpdateInput(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        if (
            automationData == null ||
            String.isBlank(automationId) ||
            !Schema.sObjectType.Communication_Automation__c.isUpdateable()
        ) {
            throw new AuraHandledException('Failed to update automation.');
        }
    }

    /**
     * @description Loads the existing automation record
     * @param automationId The automation ID
     * @return Communication_Automation__c The existing automation record
     */
    private static Communication_Automation__c loadExistingAutomation(String automationId) {
        return [
            SELECT Id, Name, Is_Active__c, Schedule_Frequency__c, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
            LIMIT 1
        ];
    }

    /**
     * @description Validates execution time for daily frequency
     * @param automationData The automation configuration data
     */
    private static void validateExecutionTime(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        if (automationData.scheduleFrequency == 'Daily' && String.isBlank(automationData.executionTime)) {
            throw new AuraHandledException('Execution Time is required for Daily frequency automations.');
        }
    }

    /**
     * @description Updates the automation fields with new data
     * @param existingAutomation The existing automation record
     * @param automationData The automation configuration data
     */
    private static void updateAutomationFields(
        Communication_Automation__c existingAutomation,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        existingAutomation.Name = automationData.automationName;
        existingAutomation.Target_Object__c = automationData.targetObject;
        existingAutomation.Lifecycle_Stage__c = automationData.lifecycleStage;
        existingAutomation.Schedule_Frequency__c = automationData.scheduleFrequency;
        existingAutomation.Execution_Time__c = automationData.scheduleFrequency == 'Daily'
            ? RI_CommunicationAutomationUtils.parseDateTime(automationData.executionTime)
            : existingAutomation.Execution_Time__c;
        existingAutomation.Next_Execution_Time__c = RI_CommunicationAutomationUtils.parseDateTime(
            automationData.executionTime
        );
        existingAutomation.Is_Active__c = automationData.isActive != null
            ? Boolean.valueOf(automationData.isActive)
            : false;
        existingAutomation.Description__c = automationData.description;
        existingAutomation.Where_Clause__c = automationData.whereClause;
    }
}
