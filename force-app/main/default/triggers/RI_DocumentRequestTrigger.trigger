trigger RI_DocumentRequestTrigger on Document_Request__c (after insert) {
    new RI_Document_Request(Trigger.new).execute();
}