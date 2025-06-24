trigger RI_NotesTrigger on RI_Notes__c(before delete, before update) {
    RI_NotesTriggerHandler.preventDeleteAndUpdate(
        Trigger.isDelete ? Trigger.old : Trigger.new,
        Trigger.isDelete,
        Trigger.isUpdate
    );
}
