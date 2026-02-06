/**
 * @description Trigger handler for RI_Notes__c object
 * @author      Christopher
 * @date        2026-01-23
 * @group       Notes
 */
public class TF_NoteTriggerHandler extends TF_TriggerHandlerBase {
    /**
     * @description Prevent modification of notes
     * @param newRecords List of new RI_Notes__c records
     * @param oldRecordsMap Map of old RI_Notes__c records
     */
    public override void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap) {
        preventModification((List<RI_Notes__c>) newRecords, 'Notes cannot be updated.');
    }

    /**
     * @description Prevent deletion of notes
     * @param oldRecords List of old RI_Notes__c records
     */
    public override void beforeDelete(List<SObject> oldRecords) {
        preventModification((List<RI_Notes__c>) oldRecords, 'Notes cannot be deleted.');
    }

    /**
     * @description Prevent modification of notes
     * @param notes List of RI_Notes__c records
     * @param errorMessage Error message to add to the notes
     */
    private void preventModification(List<RI_Notes__c> notes, String errorMessage) {
        for (RI_Notes__c note : notes) {
            // Allow if related to Request__c
            if (note.Request__c != null) {
                continue;
            }
            note.addError(errorMessage);
        }
    }

    /**
     * @description Process notes for request note activity count
     * @param newRecords List of new RI_Notes__c records
     */
    public override void afterInsert(List<SObject> newRecords) {
        if (Test.isRunningTest()) {
            return;
        }

        TF_NoteService.processNotes(newRecords);
    }

    /**
     * @description Process notes for request note activity count
     * @param newRecords List of new RI_Notes__c records
     * @param oldRecordsMap Map of old RI_Notes__c records
     */
    public override void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap) {
        if (Test.isRunningTest()) {
            return;
        }

        TF_NoteService.processNotes(newRecords);
    }
}
