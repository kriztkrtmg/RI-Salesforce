/**
 * @description Utility class for Communication Automation save operations
 *              Contains helper methods to reduce complexity in RI_CommAutomationSaveHelper
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationSaveUtil {
    /**
     * @description Validates input data for saving automation
     * @param automationData The automation configuration data
     */
    public static void validateSaveInput(RI_CommAutomationWrapperHelper.AutomationData automationData) {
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
    public static Communication_Automation__c createAutomationRecord(
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        DateTime parsedExecutionTime = parseExecutionTime(automationData);

        // Determine owner
        String finalOwnerId = String.isNotBlank(automationData.ownerId) ? automationData.ownerId : UserInfo.getUserId();

        // Default role to 'Producer' if not specified
        String finalRole = String.isNotBlank(automationData.automationRole)
            ? automationData.automationRole
            : 'Producer';

        // Apply role-based filter to where clause
        String finalWhereClause = RI_CommAutomationRoleFilter.appendRoleBasedFilter(
            automationData.whereClause,
            automationData.targetObject,
            finalRole,
            finalOwnerId
        );

        return new Communication_Automation__c(
            Name = automationData.automationName,
            Target_Object__c = automationData.targetObject,
            Lifecycle_Stage__c = automationData.lifecycleStage,
            Schedule_Frequency__c = automationData.scheduleFrequency,
            Execution_Time__c = parsedExecutionTime,
            Next_Execution_Time__c = parsedExecutionTime,
            Is_Active__c = automationData.isActive != null ? Boolean.valueOf(automationData.isActive) : false,
            Description__c = automationData.description,
            OwnerId = finalOwnerId,
            Role__c = finalRole,
            Where_Clause__c = finalWhereClause
        );
    }

    /**
     * @description Parses the execution time based on schedule frequency
     * @param automationData The automation configuration data
     * @return DateTime The parsed execution time
     */
    public static DateTime parseExecutionTime(RI_CommAutomationWrapperHelper.AutomationData automationData) {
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
    public static void scheduleAutomationIfActive(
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
     * @description Validates input data for updating automation
     * @param automationId The automation ID
     * @param automationData The automation configuration data
     */
    public static void validateUpdateInput(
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
    public static Communication_Automation__c loadExistingAutomation(String automationId) {
        return [
            SELECT Id, Name, Is_Active__c, Schedule_Frequency__c, Execution_Time__c, OwnerId, Role__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
            LIMIT 1
        ];
    }

    /**
     * @description Validates execution time for daily frequency
     * @param automationData The automation configuration data
     */
    public static void validateExecutionTime(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        if (automationData.scheduleFrequency == 'Daily' && String.isBlank(automationData.executionTime)) {
            throw new AuraHandledException('Execution Time is required for Daily frequency automations.');
        }
    }

    /**
     * @description Updates the automation fields with new data
     * @param existingAutomation The existing automation record
     * @param automationData The automation configuration data
     */
    public static void updateAutomationFields(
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

        // Update owner if provided, otherwise keep existing
        if (String.isNotBlank(automationData.ownerId)) {
            existingAutomation.OwnerId = automationData.ownerId;
        }

        // Update role if provided, otherwise keep existing
        if (String.isNotBlank(automationData.automationRole)) {
            existingAutomation.Role__c = automationData.automationRole;
        }

        // Apply role-based filter to where clause
        String finalWhereClause = RI_CommAutomationRoleFilter.appendRoleBasedFilter(
            automationData.whereClause,
            automationData.targetObject,
            existingAutomation.Role__c,
            existingAutomation.OwnerId
        );

        existingAutomation.Where_Clause__c = finalWhereClause;
    }
}
