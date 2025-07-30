/**
 * @description       : Trigger to handle VRNA__Policy__c object.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-14-2025
 * @last modified by  : Ranjan Koirala
 **/

trigger PolicyTrigger on VRNA__Policy__c(
    before insert,
    before update,
    after insert,
    after update,
    before delete,
    after delete,
    after undelete
) {
    TF_TriggerHandlerFactory.execute(new TF_PolicyTriggerHandler());
}
