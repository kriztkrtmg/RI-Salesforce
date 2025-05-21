trigger RI_CallLogTrigger on Call_Log__c (after insert, after update) {
    RI_Call_Log.execute(Trigger.old, Trigger.new);
}