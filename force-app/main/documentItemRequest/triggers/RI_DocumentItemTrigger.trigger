/**
 * @description       : Trigger for Document_Item__c to update Policy compliance fields
 * @author            : Auto
 * @last modified on  : 2025-01-16
 **/
trigger RI_DocumentItemTrigger on Document_Item__c(after insert, after update) {
    RI_DocumentItemTriggerHandler.handleAfterInsertUpdate(Trigger.new, Trigger.oldMap);
}
