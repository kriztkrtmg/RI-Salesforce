/**
 * @description Trigger handler for RI_Notes__c object
 * @author      Binod Mishra
 * @date        2025-06-04
 * @group       Notes
 */
public class RI_NotesTriggerHandler {
    /**
     * @description Prevent deletion and update of notes
     * @param notes List of notes to prevent deletion and update
     * @param isDelete Boolean indicating if the trigger is in delete mode
     * @param isUpdate Boolean indicating if the trigger is in update mode
     */
    // public static void preventDeleteAndUpdate(List<RI_Notes__c> notes, Boolean isDelete, Boolean isUpdate) {
    //     if (isDelete) {
    //         for (RI_Notes__c note : notes) {
    //             note.addError('Notes cannot be deleted.');
    //         }
    //     }
    //     if (isUpdate) {
    //         for (RI_Notes__c note : notes) {
    //             note.addError('Notes cannot be updated.');
    //         }
    //     }
    // }
}
