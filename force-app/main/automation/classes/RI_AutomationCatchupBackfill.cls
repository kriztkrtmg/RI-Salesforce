/**
 * @description One-time migration helper for the lifecycle-automation catch-up window rollout.
 *              Populates:
 *                - Communication_Automation__c.Catchup_Baseline_Time__c:
 *                    Active + Last_Execution_Time__c set → baseline = Last_Execution_Time__c
 *                    Active + never fired                → baseline = System.now()
 *                    Inactive                            → baseline stays null
 *                - RI_Log__c.Anchor_Date_Value__c on recent (LAST_N_DAYS:2) Success rows null-valued.
 *              Invoked via scripts/pipeline/backfillRILogAnchorDateValue.apex.
 */
public with sharing class RI_AutomationCatchupBackfill {
    public static void run() {
        backfillCatchupBaselines();
        backfillRILogAnchorValues();
    }

    @TestVisible
    private static void backfillCatchupBaselines() {
        List<Communication_Automation__c> toUpdate = new List<Communication_Automation__c>();
        for (Communication_Automation__c a : [
            SELECT Id, Is_Active__c, Last_Execution_Time__c, Catchup_Baseline_Time__c
            FROM Communication_Automation__c
            WHERE
                Biz_Days_From_Anchor__c != NULL
                AND Schedule_Frequency__c = 'Daily'
                AND Catchup_Baseline_Time__c = NULL
        ]) {
            if (a.Is_Active__c == true) {
                a.Catchup_Baseline_Time__c = (a.Last_Execution_Time__c != null)
                    ? a.Last_Execution_Time__c
                    : System.now();
                toUpdate.add(a);
            }
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
        Logger.info('RI_AutomationCatchupBackfill: baseline populated for ' + toUpdate.size() + ' active automations');
    }

    @TestVisible
    private static void backfillRILogAnchorValues() {
        // Resolve anchor field path for every biz-days automation up front.
        Map<Id, String> anchorFieldByAutomation = new Map<Id, String>();
        Map<Id, Communication_Automation__c> autos = new Map<Id, Communication_Automation__c>(
            [
                SELECT Id, Lifecycle_Stage__c, Period__c, Sub_Menu__c, Target_Object__c, Biz_Days_From_Anchor__c
                FROM Communication_Automation__c
                WHERE Biz_Days_From_Anchor__c != NULL AND Schedule_Frequency__c = 'Daily'
            ]
        );
        for (Communication_Automation__c a : autos.values()) {
            Lifecycle_Stage_Mapping__c m = RI_CommAutomationSchedulerHelper.findMappingForAutomation(a);
            if (m != null && String.isNotBlank(m.Anchor_Date_Field__c)) {
                anchorFieldByAutomation.put(a.Id, m.Anchor_Date_Field__c);
            }
        }
        if (anchorFieldByAutomation.isEmpty()) {
            Logger.info(
                'RI_AutomationCatchupBackfill: no biz-days automations with resolvable anchor — nothing to backfill on RI_Log__c'
            );
            return;
        }

        // Gather candidate RI_Log__c rows (recent Success with null anchor) grouped by automation.
        Map<Id, Set<String>> recordIdsByAutomation = new Map<Id, Set<String>>();
        Map<Id, List<RI_Log__c>> logsByAutomation = new Map<Id, List<RI_Log__c>>();
        for (RI_Log__c log : [
            SELECT Id, Communication_Automation__c, Record_ID__c, SObject_Type__c
            FROM RI_Log__c
            WHERE
                Communication_Automation__c IN :anchorFieldByAutomation.keySet()
                AND Status__c = 'Success'
                AND Action__c IN ('Email Sent', 'SMS Sent', 'Task Created')
                AND CreatedDate = LAST_N_DAYS:2
                AND Anchor_Date_Value__c = NULL
                AND Record_ID__c != NULL
        ]) {
            if (!recordIdsByAutomation.containsKey(log.Communication_Automation__c)) {
                recordIdsByAutomation.put(log.Communication_Automation__c, new Set<String>());
                logsByAutomation.put(log.Communication_Automation__c, new List<RI_Log__c>());
            }
            recordIdsByAutomation.get(log.Communication_Automation__c).add(log.Record_ID__c);
            logsByAutomation.get(log.Communication_Automation__c).add(log);
        }

        List<RI_Log__c> toUpdate = new List<RI_Log__c>();
        for (Id autoId : recordIdsByAutomation.keySet()) {
            String anchorField = anchorFieldByAutomation.get(autoId);
            String targetObject = autos.get(autoId).Target_Object__c;
            Set<String> ids = recordIdsByAutomation.get(autoId);
            String soql =
                'SELECT Id, ' +
                String.escapeSingleQuotes(anchorField) +
                ' FROM ' +
                String.escapeSingleQuotes(targetObject) +
                ' WHERE Id IN :ids';
            Map<Id, SObject> targetMap = new Map<Id, SObject>();
            try {
                for (SObject t : Database.query(soql)) {
                    targetMap.put((Id) t.get('Id'), t);
                }
            } catch (Exception e) {
                Logger.error(
                    'RI_AutomationCatchupBackfill: target query failed for automation ' +
                        autoId +
                        ': ' +
                        e.getMessage(),
                    e
                );
                continue;
            }
            for (RI_Log__c log : logsByAutomation.get(autoId)) {
                SObject t = targetMap.get((Id) log.Record_ID__c);
                if (t == null) {
                    continue;
                }
                Object anchorVal = readNestedField(t, anchorField);
                Date anchorDate = toDate(anchorVal);
                if (anchorDate != null) {
                    log.Anchor_Date_Value__c = anchorDate;
                    toUpdate.add(log);
                }
            }
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
        Logger.info(
            'RI_AutomationCatchupBackfill: backfilled Anchor_Date_Value__c on ' + toUpdate.size() + ' RI_Log__c rows'
        );
    }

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
