trigger RI_TaskTrigger on Task(before insert, after insert, before update, after update, after delete) {
    TF_TriggerHandlerFactory.execute(new TF_TaskTriggerHandler());
}
