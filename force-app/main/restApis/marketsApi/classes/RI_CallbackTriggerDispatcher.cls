/**
 * @description Generic, metadata-driven callback dispatcher (§7.3).
 *
 * Invoked from an `after update` trigger on any watched SObject. Routing is
 * driven by `RI_CallbackTriggerConfig__mdt` (one row per watched SObject), so
 * onboarding a new watched object/event is config + one trigger line — no
 * change to this class.
 *
 * Flow (bulk-safe; no SOQL/DML in loops):
 *   1. Read the config row for the SObject. No config → no-op.
 *   2. Filter to records where ≥1 configured watched field actually changed
 *      (old vs new).
 *   3. Query active Callback__c subscriptions matching
 *      (Target_Object__c, Target_Record_Id__c IN changedIds, Event_Type__c).
 *   4. Enqueue one `RI_CallbackDeliveryJob` per subscription, carrying the
 *      old/new snapshot for that record so the payload builder can compute
 *      previousStatus etc.
 *
 * Async delivery means the originating transaction is never blocked by partner
 * availability.
 *
 * Part of the generic `RI_Callback*` framework currently housed in marketsApi;
 * extractable to a dedicated module later.
 */
public with sharing class RI_CallbackTriggerDispatcher {
    @TestVisible
    private static List<RI_CallbackTriggerConfig__mdt> configOverride;

    /**
     * @description Entry point. Dispatch callbacks for an after-update on `sObjectName`.
     * @param sObjectName  API name of the updated SObject (e.g. 'Appointment__c').
     * @param oldMap       Trigger.oldMap (pre-update snapshots).
     * @param newMap       Trigger.newMap (post-update snapshots).
     */
    public static void run(String sObjectName, Map<Id, SObject> oldMap, Map<Id, SObject> newMap) {
        try {
            if (newMap == null || newMap.isEmpty()) {
                return;
            }

            RI_CallbackTriggerConfig__mdt config = getConfig(sObjectName);
            if (config == null) {
                Logger.debug('No callback trigger config for SObject ' + sObjectName + '; dispatcher no-op');
                return;
            }

            List<String> watchedFields = splitFields(config.Watched_Fields__c);
            if (watchedFields.isEmpty()) {
                Logger.debug('Callback config for ' + sObjectName + ' has no watched fields; dispatcher no-op');
                return;
            }

            Set<Id> changedIds = findChangedIds(watchedFields, oldMap, newMap);
            if (changedIds.isEmpty()) {
                Logger.debug('No watched-field changes on ' + sObjectName + '; dispatcher no-op');
                return;
            }
            Logger.info(
                'Callback dispatcher: ' +
                    changedIds.size() +
                    ' changed ' +
                    sObjectName +
                    ' record(s) for event ' +
                    config.Event_Type__c
            );

            List<Callback__c> subscriptions = [
                SELECT
                    Id,
                    Target_Object__c,
                    Target_Record_Id__c,
                    Source__c,
                    Event_Type__c,
                    Trigger_Field__c,
                    Callback_URL__c,
                    Signature_Scheme__c,
                    External_Reference_Id__c,
                    Failure_Count__c
                FROM Callback__c
                WHERE
                    Target_Object__c = :sObjectName
                    AND Target_Record_Id__c IN :toStringSet(changedIds)
                    AND Active__c = TRUE
                    AND Event_Type__c = :config.Event_Type__c
            ];
            if (subscriptions.isEmpty()) {
                Logger.info('No active Callback__c subscriptions match the changed ' + sObjectName + ' records');
                return;
            }

            Integer enqueued = 0;
            for (Callback__c subscription : subscriptions) {
                Id targetId = (Id) subscription.Target_Record_Id__c;
                SObject oldRecord = oldMap == null ? null : oldMap.get(targetId);
                SObject newRecord = newMap.get(targetId);
                if (newRecord == null) {
                    continue;
                }
                System.enqueueJob(
                    new RI_CallbackDeliveryJob(subscription.Id, config.Payload_Builder__c, oldRecord, newRecord)
                );
                enqueued++;
            }
            Logger.info('Callback dispatcher enqueued ' + enqueued + ' delivery job(s)');
        } catch (Exception e) {
            Logger.error('Callback dispatcher failed for ' + sObjectName + ': ' + e.getMessage(), e);
            throw e;
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Resolve the trigger config for an SObject. Honors a TestVisible override so
     *              tests can inject config without depending on org CMDT rows.
     * @param sObjectName  API name to look up.
     * @return             Matching config row, or null when none is configured.
     */
    private static RI_CallbackTriggerConfig__mdt getConfig(String sObjectName) {
        List<RI_CallbackTriggerConfig__mdt> rows = configOverride != null
            ? configOverride
            : [
                  SELECT SObject__c, Watched_Fields__c, Event_Type__c, Payload_Builder__c
                  FROM RI_CallbackTriggerConfig__mdt
                  WHERE SObject__c = :sObjectName
                  LIMIT 1
              ];
        for (RI_CallbackTriggerConfig__mdt row : rows) {
            if (row.SObject__c == sObjectName) {
                return row;
            }
        }
        return null;
    }

    /**
     * @description Collect the Ids of records where ≥1 watched field changed value.
     * @param watchedFields  API field names to compare.
     * @param oldMap         Pre-update snapshots (null treats every record as changed).
     * @param newMap         Post-update snapshots.
     * @return               Set of changed record Ids.
     */
    private static Set<Id> findChangedIds(
        List<String> watchedFields,
        Map<Id, SObject> oldMap,
        Map<Id, SObject> newMap
    ) {
        Set<Id> changedIds = new Set<Id>();
        for (Id recordId : newMap.keySet()) {
            SObject newRecord = newMap.get(recordId);
            SObject oldRecord = oldMap == null ? null : oldMap.get(recordId);
            if (oldRecord == null) {
                changedIds.add(recordId);
                continue;
            }
            for (String field : watchedFields) {
                if (newRecord.get(field) != oldRecord.get(field)) {
                    changedIds.add(recordId);
                    break;
                }
            }
        }
        return changedIds;
    }

    /**
     * @description Split a semicolon-delimited field list, trimming and dropping blanks.
     * @param raw  Raw Watched_Fields__c value.
     * @return     List of field API names.
     */
    private static List<String> splitFields(String raw) {
        List<String> result = new List<String>();
        if (String.isBlank(raw)) {
            return result;
        }
        for (String part : raw.split(';')) {
            if (String.isNotBlank(part)) {
                result.add(part.trim());
            }
        }
        return result;
    }

    /**
     * @description Convert a Set<Id> to a Set<String> for the text-field bind on Target_Record_Id__c.
     * @param ids  Changed record Ids.
     * @return     Their 18-char string forms.
     */
    private static Set<String> toStringSet(Set<Id> ids) {
        Set<String> result = new Set<String>();
        for (Id value : ids) {
            result.add(String.valueOf(value));
        }
        return result;
    }
}
