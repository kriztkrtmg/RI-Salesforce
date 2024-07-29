/**
 * AFTER:
 * 		INSERT:
 * 			a. [createInboundLeadForm] - Method to create Inbound Lead Form
 * 			b. [shareIBLFWithAgencyMembers] - Method to share IBLF records with Agency Members
 * 		UPDATE:
 * 			a. [updateInboundLeadForm] - Method to update Inbound Lead Form
 *          b. [shareIBLFWithAgencyMembers] - Method to share IBLF records with Agency Members (for owner updated IBLF records)
 */

trigger RI_InboundLeadFormTrigger on Inbound_Lead_Form__c(after insert, after update) {
	RI_Inbound_Lead_Form.execute(Trigger.old, Trigger.new);
}
