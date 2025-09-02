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
     * @return List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> List of skipped automation records
     */
    public static List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> getSkippedAutomationRecords(
        String automationId,
        String startDateStr,
        String endDateStr
    ) {
        try {
            if (String.isBlank(automationId)) {
                Logger.warn('getSkippedAutomationRecords: automationId is blank, returning empty list');
                return new List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper>();
            }

            if (!Schema.sObjectType.Skipped_Automation__c.isAccessible()) {
                Logger.warn(
                    'getSkippedAutomationRecords: Skipped_Automation__c is not accessible, returning empty list'
                );
                return new List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper>();
            }

            Date startDate = null;
            Date endDate = null;

            if (String.isNotBlank(startDateStr)) {
                try {
                    startDate = Date.valueOf(startDateStr);
                } catch (Exception e) {
                    Logger.warn(
                        'getSkippedAutomationRecords: Invalid start date format: ' +
                            startDateStr +
                            ', error: ' +
                            e.getMessage()
                    );
                    return new List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper>();
                }
            }

            if (String.isNotBlank(endDateStr)) {
                try {
                    endDate = Date.valueOf(endDateStr);
                } catch (Exception e) {
                    Logger.warn(
                        'getSkippedAutomationRecords: Invalid end date format: ' +
                            endDateStr +
                            ', error: ' +
                            e.getMessage()
                    );
                    return new List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper>();
                }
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
            return new List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper>();
        }
    }
}
