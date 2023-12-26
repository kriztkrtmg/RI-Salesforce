trigger RI_Outreach_HandleFormsTrigger on Outreach__c (after insert) {
    RI_Outreach_HandleForms.handleOutreachForms(Trigger.new);
}
