/**
 * @description       :
 * @author            : Sandeep S
 * @group             :
 * @last modified on  : 22-04-2025
 **/

/* 
 * Trigger for VRNA__PL_Schedule__c to handle insert, update, and delete events
 * This triggers sync the Mortgagee info from schedules with Rank 1 to corresponding policies
*/
trigger RI_PLScheduleTrigger on VRNA__PL_Schedule__c (
    before update, after insert, after delete
) {
    RI_PLScheduleHandler.handle(Trigger.new, Trigger.oldMap, Trigger.operationType);
}