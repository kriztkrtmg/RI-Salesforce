/**
 * @description Helper class for Communication Automation scheduling operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationSchedulingHelper {
    /**
     * @description Handles scheduling updates for automation
     * @param automation The automation record
     * @param automationData The automation data
     */
    public static void handleSchedulingUpdate(
        Communication_Automation__c automation,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        // Parse execution time if needed
        if (!Schema.sObjectType.Communication_Automation__c.isUpdateable()) {
            return;
        }
        DateTime parsedExecutionTime = null;
        if (automationData.scheduleFrequency == 'Daily') {
            parsedExecutionTime = RI_CommunicationAutomationUtils.parseDateTime(automationData.executionTime);
        } else {
            parsedExecutionTime = DateTime.now();
        }

        // Update the automation
        automation.Execution_Time__c = parsedExecutionTime;
        update automation;

        // Handle scheduling changes
        Logger.info(
            'SchedulingHelper.updateScheduling - ' +
                automation.Name +
                ' (ID: ' +
                automation.Id +
                ', Active: ' +
                automation.Is_Active__c +
                ', Frequency: ' +
                automationData.scheduleFrequency +
                ', Execution Time: ' +
                parsedExecutionTime +
                ')'
        );

        if (automation.Is_Active__c) {
            try {
                RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);
            } catch (Exception e) {
                Logger.error(
                    'SchedulingHelper.updateScheduling - Error: ' + e.getMessage() + ' | ' + e.getStackTraceString(),
                    e
                );
                // For "Once" automations, scheduling errors may be expected if time is in the past
                if (automationData.scheduleFrequency == 'Once') {
                    Logger.info(
                        'SchedulingHelper.updateScheduling - "Once" automation scheduling failed (may be expected for past times)'
                    );
                }
            }
        } else if (!automation.Is_Active__c) {
            try {
                RI_CommAutomationSchedulerUtils.removeAutomationSchedule(automation.Id);
            } catch (Exception e) {
                Logger.error('SchedulingHelper.updateScheduling - Error removing schedule: ' + e.getMessage(), e);
            }
        }
    }
}
