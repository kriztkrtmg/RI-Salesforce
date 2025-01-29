trigger RI_CallLogTrigger on Call_Log__c (after insert) {
    RI_Call_Log.execute(Trigger.new);
}