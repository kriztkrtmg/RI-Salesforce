trigger Trigger_InboundLeadForm_AfterUpdate on Inbound_Lead_Form__c (after update) {
    TA_InboundLeadForm_HandleForms.updateInboundLeadForm(Trigger.new, Trigger.old);
}