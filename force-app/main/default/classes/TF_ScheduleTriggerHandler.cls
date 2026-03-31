/**
 * @description       : Concrete Implementation for VRNA__PL_Schedule__c Trigger Handler.
 *                      Consolidates logic from RI_ScheduleTrigger (RI_Schedule) and
 *                      RI_PLScheduleTrigger (RI_PLScheduleHandler).
 *                      Note: afterUpdate is intentionally omitted — neither the original
 *                      RI_Schedule nor RI_PLScheduleHandler had afterUpdate logic.
 * @author            : Renegade Engineering
 * @group             : Trigger Framework
 * @last modified on  : 03-04-2026
 * @last modified by  : Renegade Engineering
 **/

public class TF_ScheduleTriggerHandler extends TF_TriggerHandlerBase {
    public override void beforeInsert(List<SObject> newRecords) {
        RI_Schedule.handleScheduleBeforeInsert((List<VRNA__PL_Schedule__c>) newRecords);
    }

    public override void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap) {
        List<VRNA__PL_Schedule__c> schedules = (List<VRNA__PL_Schedule__c>) newRecords;
        Map<Id, VRNA__PL_Schedule__c> oldMap = (Map<Id, VRNA__PL_Schedule__c>) oldRecordsMap;
        RI_Schedule.handleScheduleBeforeUpdate(schedules);
        RI_PLScheduleHandler.handleBeforeUpdate(schedules, oldMap);
    }

    public override void afterInsert(List<SObject> newRecords) {
        RI_PLScheduleHandler.handleAfterInsert((List<VRNA__PL_Schedule__c>) newRecords);
    }

    public override void afterDelete(List<SObject> oldRecords) {
        RI_PLScheduleHandler.handleAfterDelete((List<VRNA__PL_Schedule__c>) oldRecords);
    }
}
