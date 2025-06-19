trigger RI_CallLogTrigger on Call_Log__c(after insert, after update) {
    RI_CallLog.execute(Trigger.old, Trigger.new);
}
