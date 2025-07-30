/**
 * @description       : Trigger to handle Call_Log__c object.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-14-2025
 * @last modified by  : Ranjan Koirala
 **/

trigger CallLogTrigger on Call_Log__c(
    before insert,
    before update,
    after insert,
    after update,
    before delete,
    after delete,
    after undelete
) {
    TF_TriggerHandlerFactory.execute(new TF_CallLogTriggerHandler());
}
