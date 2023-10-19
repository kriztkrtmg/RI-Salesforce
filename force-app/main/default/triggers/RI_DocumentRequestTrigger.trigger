trigger RI_DocumentRequestTrigger on Document_Request__c (before insert, after insert, before update, after update) {
    new RI_Document_Request(Trigger.new, Trigger.oldMap).execute();
}