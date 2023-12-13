/**
 * AFTER:
 * 		INSERT:
 * 			a. [createInboundLeadForm] - Method to insert Inbound Lead Form
 * 			b. [shareIblfWithAgencyMembers] - Method to share Inbound Form Lead with Agency Members belonging to same agency
 * 		UPDATE:
 * 			a. [updateInboundLeadForm] - Method to update Inbound Lead Form
 */
trigger RI_InboundLeadFormTrigger on Inbound_Lead_Form__c (after insert, after update) {
    new RI_Inbound_Lead_Form(Trigger.new, Trigger.oldMap).execute();
}