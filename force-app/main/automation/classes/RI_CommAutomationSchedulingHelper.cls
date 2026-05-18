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
        // Use the shared parser that handles both formats (bare 'HH:mm' from the new drawer
        // and ISO 'yyyy-MM-ddTHH:mm…' from the legacy modal). The previous direct call to
        // parseDateTime required the 'T' separator and returned null for drawer payloads —
        // that null then overwrote the in-memory Execution_Time__c, causing scheduleAutomation
        // to early-return and leaving the cron job stale (or, when paired with a name
        // collision after abortJob, removed entirely).
        DateTime parsedExecutionTime = RI_CommAutomationSaveUtil.parseExecutionTime(automationData);
        automation.Execution_Time__c = parsedExecutionTime;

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
                String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);
                if (String.isNotBlank(jobId)) {
                    automation.Job_Id__c = jobId;
                    update automation;
                } else {
                    throw new RI_CommAutomationException('Failed to schedule automation: ' + automation.Name);
                }
            } catch (Exception e) {
                Logger.error(
                    'SchedulingHelper.updateScheduling - Error: ' + e.getMessage() + ' | ' + e.getStackTraceString(),
                    e
                );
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
