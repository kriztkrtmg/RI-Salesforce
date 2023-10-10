/**
 * Common Trigger for Inbound_Lead_Form__c
 */
trigger RI_InboundLeadFormTrigger on Inbound_Lead_Form__c (after insert, after update) {
    new RI_Inbound_Lead_Form(Trigger.new, Trigger.oldMap).execute();
}