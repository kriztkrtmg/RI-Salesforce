/**
 * @description Helper class for Communication Automation dashboard and summary operations
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationDashboardHelper {
    /**
     * @description Gets summary counts for automation dashboard
     * @return Map<String, Integer> Summary counts for active, inactive, daily, and today
     */
    public static Map<String, Integer> getAutomationSummaryCounts() {
        try {
            if (!Schema.sObjectType.Communication_Automation__c.isAccessible()) {
                return new Map<String, Integer>();
            }
            // Get all automations
            List<Communication_Automation__c> automations = [
                SELECT Id, Is_Active__c, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
                FROM Communication_Automation__c
                WHERE Id != NULL AND Schedule_Frequency__c != 'Immediate'
            ];

            return getAutomationSummaryCounts(automations);
        } catch (Exception e) {
            return new Map<String, Integer>();
        }
    }

    /**
     * @description Gets summary counts for a list of automations
     * @param automations List of automations
     * @return Map<String, Integer> Summary counts for active, inactive, daily, and today
     */
    private static Map<String, Integer> getAutomationSummaryCounts(List<Communication_Automation__c> automations) {
        try {
            Map<String, Integer> summaryCounts = new Map<String, Integer>();
            Integer activeCount = 0;
            Integer inactiveCount = 0;
            Integer dailyCount = 0;
            Integer todayCount = 0;

            Date today = Date.today();
            for (Communication_Automation__c automation : automations) {
                if (automation.Is_Active__c == true) {
                    activeCount++;
                } else {
                    inactiveCount++;
                }

                if (automation.Is_Active__c == true && automation.Schedule_Frequency__c == 'Daily') {
                    dailyCount++;
                }

                // Check if automation is triggering today based on Next_Execution_Time__c
                if (automation.Is_Active__c == true && automation.Next_Execution_Time__c != null) {
                    if (automation.Next_Execution_Time__c.date() == today) {
                        todayCount++;
                    }
                }
            }

            summaryCounts.put('active', activeCount);
            summaryCounts.put('inactive', inactiveCount);
            summaryCounts.put('daily', dailyCount);
            summaryCounts.put('today', todayCount);
            return summaryCounts;
        } catch (Exception e) {
            return new Map<String, Integer>();
        }
    }

    /**
     * @description Gets record counts for all automations based on their where clauses
     * @return List<RI_CommAutomationWrapperHelper.RecordCountWrapper> List of automation record counts
     */
    public static List<RI_CommAutomationWrapperHelper.RecordCountWrapper> getAutomationRecordCounts() {
        try {
            List<RI_CommAutomationWrapperHelper.RecordCountWrapper> automationCounts = new List<RI_CommAutomationWrapperHelper.RecordCountWrapper>();

            // Get all active automations with their where clauses and agent/agency filters
            List<Communication_Automation__c> automations = [
                SELECT Id, Name, Target_Object__c, Where_Clause__c, Is_Active__c
                FROM Communication_Automation__c
                WHERE Is_Active__c = TRUE
            ];

            for (Communication_Automation__c automation : automations) {
                try {
                    Integer recordCount = RI_CommunicationAutomationDataHelper.getRecordCountForAutomation(automation);
                    automationCounts.add(
                        new RI_CommAutomationWrapperHelper.RecordCountWrapper(automation.Id, recordCount)
                    );
                } catch (Exception e) {
                    Logger.error('Error getting count for automation ' + automation.Name + ': ' + e.getMessage(), e);
                    automationCounts.add(new RI_CommAutomationWrapperHelper.RecordCountWrapper(automation.Id, -1)); // -1 indicates error
                }
            }

            return automationCounts;
        } catch (Exception e) {
            Logger.error('Error getting automation record counts: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting record counts: ' + e.getMessage());
        }
    }
}
