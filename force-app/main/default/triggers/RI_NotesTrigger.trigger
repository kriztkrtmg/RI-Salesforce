trigger RI_NotesTrigger on RI_Notes__c(before delete, before update, after insert, after update) {
    // RI_NotesTriggerHandler.preventDeleteAndUpdate(
    //     Trigger.isDelete ? Trigger.old : Trigger.new,
    //     Trigger.isDelete,
    //     Trigger.isUpdate
    // );

    TF_TriggerHandlerFactory.execute(new TF_NoteTriggerHandler());
}
