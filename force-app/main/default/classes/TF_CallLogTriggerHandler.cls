/**
 * @description       : Concrete Implementation for Call_Log__c Trigger Handler.
 * 						Handles trigger events and validation logic specific to
 * 						the Call Logs object.
 *                      Migrated from RI_CallLog legacy trigger handler.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 03-04-2026
 * @last modified by  : Renegade Engineering
 **/

public class TF_CallLogTriggerHandler extends TF_TriggerHandlerBase {
    /**
     * @description Handles post-insert logic — creates junction and event records.
     * Migrated from RI_CallLog.AfterInsert.
     * @param newCallLogs List of newly inserted Call_Log__c records.
     */
    public override void afterInsert(List<SObject> newCallLogs) {
        RI_CallLogJunctionHelper.createCallLogJunctionAndEvents((List<Call_Log__c>) newCallLogs);
    }

    /**
     * @description Handles post-update logic — updates policy outcomes and sends communications.
     * Migrated from RI_CallLog.AfterUpdate.
     * @param newCallLogs List of newly updated Call_Log__c records.
     * @param oldCallLogsMap Map of old Call_Log__c records by ID.
     */
    public override void afterUpdate(List<SObject> newCallLogs, Map<Id, SObject> oldCallLogsMap) {
        List<Call_Log__c> newLogs = (List<Call_Log__c>) newCallLogs;
        List<Call_Log__c> oldLogs = oldCallLogsMap != null
            ? (List<Call_Log__c>) oldCallLogsMap.values()
            : new List<Call_Log__c>();
        RI_CallLog.updatePolicyCallLogOutcomes(newLogs, oldLogs);
        RI_CallLog.processCallLogCommunications(newLogs);
    }
}
