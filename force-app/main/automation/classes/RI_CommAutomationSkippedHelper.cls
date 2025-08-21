/**
 * @description Helper class for Communication Automation skipped records operations
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationSkippedHelper {
    /**
     * @description Gets skipped automation records for a specific automation
     * @param automationId The ID of the communication automation
     * @param startDateStr Start date for filtering (optional)
     * @param endDateStr End date for filtering (optional)
     * @return List<RI_CommunicationAutomationController.SkippedAutomationWrapper> List of skipped automation records
     */
    public static List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> getSkippedAutomationRecords(
        String automationId,
        String startDateStr,
        String endDateStr
    ) {
        try {
            Date startDate = null;
            Date endDate = null;

            if (String.isNotBlank(startDateStr)) {
                startDate = Date.valueOf(startDateStr);
            }

            if (String.isNotBlank(endDateStr)) {
                endDate = Date.valueOf(endDateStr);
            }

            String query = 'SELECT Id, Name, Communication_Automation__c, Target_Record_ID__c, Target_Record_Type__c, Skipped_Date__c, CreatedDate FROM Skipped_Automation__c WHERE Communication_Automation__c = :automationId';

            List<Object> bindVariables = new List<Object>{ automationId };

            if (startDate != null) {
                query += ' AND Skipped_Date__c >= :startDate';
                bindVariables.add(startDate);
            }

            if (endDate != null) {
                query += ' AND Skipped_Date__c <= :endDate';
                bindVariables.add(endDate);
            }

            query += ' ORDER BY Skipped_Date__c DESC';

            List<Skipped_Automation__c> records = Database.query(query);

            List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> wrappers = new List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper>();

            for (Skipped_Automation__c record : records) {
                wrappers.add(new RI_CommAutomationWrapperHelper.SkippedAutomationWrapper(record));
            }

            return wrappers;
        } catch (Exception e) {
            Logger.error('Error getting skipped automation records: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting skipped automation records: ' + e.getMessage());
        }
    }
}
