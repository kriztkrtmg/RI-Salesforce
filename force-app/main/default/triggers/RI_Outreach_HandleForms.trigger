trigger RI_Outreach_HandleFormsTrigger on Outreach__c (after insert) {
    RI_OutreachTriggerHandler.handleOutreachForms(Trigger.new);
}
