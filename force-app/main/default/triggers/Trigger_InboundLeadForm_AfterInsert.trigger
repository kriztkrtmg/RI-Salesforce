trigger Trigger_InboundLeadForm_AfterInsert on Inbound_Lead_Form__c (after insert) {
    TA_InboundLeadForm_HandleForms.createInboundLeadForm(Trigger.new);
}