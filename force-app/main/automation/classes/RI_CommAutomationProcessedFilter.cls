/**
 * @description Filters out target records that have already been successfully processed by an
 *              automation. Two dedup strategies exist:
 *
 *              1) filterByPeriod (legacy) — dedups on (automation, recordId) within the current
 *                 execution period (TODAY / THIS_WEEK / THIS_MONTH). Source of truth: RI_Log__c
 *                 rows with Status__c = 'Success' and Action__c IN ('Email Sent','SMS Sent',
 *                 'Task Created'). Used by the dashboard count pipeline and the scheduler runtime
 *                 so the "Next target records" pill drops to 0 after execution AND repeat sends
 *                 are prevented if the scheduler fires again within the same period.
 *
 *              2) filterByAnchorValue (catch-up window, Task 12) — dedups on
 *                 (automation, recordId, anchor_date_value). Engaged only when the feature flag
 *                 Automation_Catchup_Settings__c.Enable_Anchor_Catchup__c is true AND the
 *                 automation has Biz_Days_From_Anchor__c set AND Schedule_Frequency__c='Daily'.
 *                 Allows the same record to be re-targeted when its anchor date shifts to a new
 *                 cycle (e.g. policy expiration date changes), and supports the catch-up window
 *                 IN-list emitted by RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition.
 *
 *              Legacy automations (no Biz_Days_From_Anchor__c) always take the period branch.
 *              See docs/superpowers/specs/2026-06-03-automation-catch-up-window-design.md §6.2.
 */
public with sharing class RI_CommAutomationProcessedFilter {
    /**
     * @description Dispatcher: routes to filterByAnchorValue when the catch-up
     *              feature is enabled for this automation; otherwise to filterByPeriod.
     * @param automation The automation; must include Id and ideally Schedule_Frequency__c.
     * @param records List of target records to filter. Returned unchanged on any defensive miss.
     * @return List<sObject> Records that have NOT been successfully processed.
     */
    public static List<sObject> filterAlreadyProcessed(Communication_Automation__c automation, List<sObject> records) {
        if (automation == null || automation.Id == null || records == null || records.isEmpty()) {
            return records;
        }
        if (shouldUseAnchorBranch(automation)) {
            return filterByAnchorValue(automation, records);
        }
        return filterByPeriod(automation, records);
    }

    /**
     * @description True when feature flag is on AND automation has biz-days configured
     *              AND Schedule_Frequency__c is 'Daily'. Defensive: getPopulatedFieldsAsMap
     *              returns the raw field map so we don't NPE if Schedule_Frequency__c
     *              wasn't selected by the caller.
     */
    private static Boolean shouldUseAnchorBranch(Communication_Automation__c automation) {
        if (!isFeatureEnabled()) {
            return false;
        }
        if (automation.Biz_Days_From_Anchor__c == null) {
            return false;
        }
        Object freqObj = automation.getPopulatedFieldsAsMap().get('Schedule_Frequency__c');
        return 'Daily'.equalsIgnoreCase(String.valueOf(freqObj));
    }

    /**
     * @description Reads the org-default Automation_Catchup_Settings__c.Enable_Anchor_Catchup__c.
     */
    private static Boolean isFeatureEnabled() {
        Automation_Catchup_Settings__c s = Automation_Catchup_Settings__c.getOrgDefaults();
        return s != null && s.Enable_Anchor_Catchup__c == true;
    }

    /**
     * @description Anchor-keyed dedup. Drops records whose (Id, anchor_date_value) appears in
     *              RI_Log__c.Anchor_Date_Value__c for a Success channel-send row. Records whose
     *              anchor value is null on the scope record stay in scope (defensive — no key
     *              derivable). Falls back to filterByPeriod when no Lifecycle_Stage_Mapping__c
     *              can be resolved for the automation.
     */
    private static List<sObject> filterByAnchorValue(Communication_Automation__c automation, List<sObject> records) {
        Lifecycle_Stage_Mapping__c mapping = RI_CommAutomationSchedulerHelper.findMappingForAutomation(automation);
        if (mapping == null || String.isBlank(mapping.Anchor_Date_Field__c)) {
            Logger.warn(
                'filterByAnchorValue: no anchor mapping for automation ' + automation.Id + ', falling back to period'
            );
            return filterByPeriod(automation, records);
        }
        String anchorFieldPath = mapping.Anchor_Date_Field__c;

        Map<Id, Date> recordIdToAnchor = new Map<Id, Date>();
        Set<Date> anchorValues = new Set<Date>();
        for (sObject r : records) {
            Id recordId = (Id) r.get('Id');
            if (recordId == null) {
                continue;
            }
            Date anchorDate = toDate(readNestedField(r, anchorFieldPath));
            if (anchorDate == null) {
                continue;
            }
            recordIdToAnchor.put(recordId, anchorDate);
            anchorValues.add(anchorDate);
        }

        Set<String> seen = new Set<String>();
        if (!recordIdToAnchor.isEmpty() && Schema.sObjectType.RI_Log__c.isAccessible()) {
            Set<String> stringIds = new Set<String>();
            for (Id i : recordIdToAnchor.keySet()) {
                stringIds.add(String.valueOf(i));
            }
            try {
                for (RI_Log__c log : [
                    SELECT Record_ID__c, Anchor_Date_Value__c
                    FROM RI_Log__c
                    WHERE
                        Communication_Automation__c = :automation.Id
                        AND Status__c = 'Success'
                        AND Action__c IN ('Email Sent', 'SMS Sent', 'Task Created')
                        AND Record_ID__c IN :stringIds
                        AND Anchor_Date_Value__c IN :anchorValues
                ]) {
                    if (String.isBlank(log.Record_ID__c) || log.Anchor_Date_Value__c == null) {
                        continue;
                    }
                    seen.add(log.Record_ID__c + '|' + log.Anchor_Date_Value__c.format());
                }
            } catch (Exception e) {
                Logger.warn('filterByAnchorValue query failed for automation ' + automation.Id + ': ' + e.getMessage());
            }
        }

        List<sObject> kept = new List<sObject>();
        for (sObject r : records) {
            Id recordId = (Id) r.get('Id');
            Date anchor = recordIdToAnchor.get(recordId);
            if (anchor == null) {
                // No derivable dedup key (null anchor or null Id) → keep defensively.
                kept.add(r);
                continue;
            }
            String key = String.valueOf(recordId) + '|' + anchor.format();
            if (!seen.contains(key)) {
                kept.add(r);
            }
        }
        Logger.info(
            'filterByAnchorValue -> automation=' +
                automation.Id +
                ', input=' +
                records.size() +
                ', seen=' +
                seen.size() +
                ', kept=' +
                kept.size()
        );
        return kept;
    }

    /**
     * @description Legacy period-based dedup. Drops records whose Ids appear in RI_Log__c as
     *              already successfully processed by this automation within the current period
     *              derived from Schedule_Frequency__c.
     *
     *              Daily / blank / unknown → period = TODAY (safe default)
     *              Weekly                   → period = THIS_WEEK
     *              Monthly                  → period = THIS_MONTH
     */
    private static List<sObject> filterByPeriod(Communication_Automation__c automation, List<sObject> records) {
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

    /**
     * @description Coerces an Object (typically a Date or DateTime from SObject.get())
     *              to Date. Returns null on any other type.
     *              Mirrors the shape of RI_CommAutomationLoggingHelper.applyAnchorDateValue
     *              for consistency. The duplication is intentional and acceptable: both
     *              callers need the same coercion but live in separate classes for layering.
     */
    private static Date toDate(Object o) {
        if (o == null) {
            return null;
        }
        if (o instanceof Date) {
            return (Date) o;
        }
        if (o instanceof DateTime) {
            return ((DateTime) o).date();
        }
        return null;
    }

    /**
     * @description Reads a (possibly nested) field value from an SObject by
     *              walking relationship parts via getSObject. Returns null on
     *              any failure so callers can fall back to anchor-null behavior.
     *              Mirrors RI_CommAutomationLoggingHelper.readNestedField — duplication
     *              accepted to avoid coupling the filter to the logging helper's privates.
     */
    private static Object readNestedField(SObject root, String path) {
        if (root == null || String.isBlank(path)) {
            return null;
        }
        String[] parts = path.split('\\.');
        SObject current = root;
        for (Integer i = 0; i < parts.size() - 1; i++) {
            if (current == null) {
                return null;
            }
            try {
                current = current.getSObject(parts[i]);
            } catch (Exception e) {
                return null;
            }
        }
        if (current == null) {
            return null;
        }
        try {
            return current.get(parts[parts.size() - 1]);
        } catch (Exception e) {
            return null;
        }
    }
}
