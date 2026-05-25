/**
 * @description Filters out target records that have already been successfully processed by an
 *              automation within its current execution period (today/this week/this month).
 *              Used by both the dashboard count pipeline and the scheduler runtime so the
 *              "Next target records" pill drops to 0 after execution AND repeat sends are
 *              prevented if the scheduler fires again within the same period.
 *
 *              Source of truth: RI_Log__c rows with Status__c = 'Success' and Action__c IN
 *              ('Email Sent','SMS Sent','Task Created') written by RI_CommAutomationLoggingHelper
 *              after each successful channel send.
 */
public with sharing class RI_CommAutomationProcessedFilter {
    /**
     * @description Drops records whose Ids appear in RI_Log__c as already successfully processed
     *              by this automation within the current period derived from Schedule_Frequency__c.
     *
     *              Daily / blank / unknown → period = TODAY (safe default)
     *              Weekly                   → period = THIS_WEEK
     *              Monthly                  → period = THIS_MONTH
     *
     * @param automation The automation; must include Id and ideally Schedule_Frequency__c.
     * @param records List of target records to filter. Returned unchanged on any defensive miss.
     * @return List<sObject> Records that have NOT been successfully processed in the current period.
     */
    public static List<sObject> filterAlreadyProcessed(Communication_Automation__c automation, List<sObject> records) {
        if (automation == null || automation.Id == null || records == null || records.isEmpty()) {
            return records;
        }

        // Defensive: not every call path SELECTs Schedule_Frequency__c. getPopulatedFieldsAsMap
        // returns null when the field wasn't queried; resolveDateLiteral safely defaults to TODAY.
        Object freqObj = automation.getPopulatedFieldsAsMap().get('Schedule_Frequency__c');
        String scheduleFrequency = freqObj == null ? null : String.valueOf(freqObj);
        Set<Id> processedIds = getProcessedRecordIds(automation.Id, scheduleFrequency);
        if (processedIds.isEmpty()) {
            return records;
        }

        List<sObject> kept = new List<sObject>();
        for (sObject r : records) {
            Id recordId = (Id) r.get('Id');
            if (recordId == null || !processedIds.contains(recordId)) {
                kept.add(r);
            }
        }
        Logger.info(
            'filterAlreadyProcessed -> automation=' +
                automation.Id +
                ', input=' +
                records.size() +
                ', processed=' +
                processedIds.size() +
                ', kept=' +
                kept.size()
        );
        return kept;
    }

    /**
     * @description Queries RI_Log__c for Record_ID__c values successfully processed by this
     *              automation in the current period.
     */
    private static Set<Id> getProcessedRecordIds(Id automationId, String scheduleFrequency) {
        Set<Id> result = new Set<Id>();
        if (automationId == null || !Schema.sObjectType.RI_Log__c.isAccessible()) {
            return result;
        }
        String dateLiteral = resolveDateLiteral(scheduleFrequency);
        // Date literals (TODAY, THIS_WEEK, THIS_MONTH) are SOQL keywords and can't be bound,
        // so we interpolate them. dateLiteral is whitelisted by resolveDateLiteral (no injection risk).
        String soql =
            'SELECT Record_ID__c FROM RI_Log__c ' +
            'WHERE Communication_Automation__c = :automationId ' +
            'AND CreatedDate = ' +
            dateLiteral +
            ' AND Status__c = \'Success\' ' +
            'AND Action__c IN (\'Email Sent\', \'SMS Sent\', \'Task Created\')';

        try {
            for (RI_Log__c log : Database.query(soql)) {
                if (String.isBlank(log.Record_ID__c)) {
                    continue;
                }
                try {
                    result.add((Id) log.Record_ID__c);
                } catch (Exception ignore) {
                    // Malformed Record_ID__c (shouldn't happen, but defensive).
                }
            }
        } catch (Exception e) {
            Logger.warn('getProcessedRecordIds query failed for automation ' + automationId + ': ' + e.getMessage());
        }
        return result;
    }

    /**
     * @description Whitelisted mapping from Schedule_Frequency__c to a SOQL date literal.
     *              Anything outside the explicit values defaults to TODAY.
     */
    private static String resolveDateLiteral(String scheduleFrequency) {
        if (String.isBlank(scheduleFrequency)) {
            return 'TODAY';
        }
        String f = scheduleFrequency.toLowerCase();
        if (f == 'weekly') {
            return 'THIS_WEEK';
        }
        if (f == 'monthly') {
            return 'THIS_MONTH';
        }
        return 'TODAY';
    }
}
