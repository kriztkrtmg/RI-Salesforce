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
    // Use switch to handle different trigger operation types
    switch on Trigger.operationType {
        
        // After insert: handle new schedule creation
        when AFTER_INSERT {
            // Sync the relevant mortgagee fields if available to related policy
            RI_PLScheduleHandler.handleAfterInsert(Trigger.new);
        }

        // Before update: detect and handle relevant field changes
        when BEFORE_UPDATE {
            // Sync the relevant mortgagee fields if available to related policy
            RI_PLScheduleHandler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
        }

        // After delete: clean up related data in parent policies
        when AFTER_DELETE {
            // Sync the relevant mortgagee fields if available to related policy
            RI_PLScheduleHandler.handleAfterDelete(Trigger.old);
        }
    }
}