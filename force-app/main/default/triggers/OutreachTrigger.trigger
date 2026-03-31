trigger OutreachTrigger on Outreach__c(
    before insert,
    before update,
    after insert,
    after update,
    before delete,
    after delete
) {
    TF_TriggerHandlerFactory.execute(new TF_OutreachTriggerHandler());
}
