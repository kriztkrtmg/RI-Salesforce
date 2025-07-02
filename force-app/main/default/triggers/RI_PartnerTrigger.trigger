/**
 * AFTER:
 * 		INSERT:
 * 			a. [sharePartnersWithAgencyMembers] - Method to share Partner records with Agency Members
 * 		UPDATE:
 * 			a. [sharePartnersWithAgencyMembers] - Method to share Partner records with Agency Members (for owner updated Partner records)
 */
trigger RI_PartnerTrigger on Partner__c(after insert, before insert, after update, before update) {
    RI_Partner.execute(Trigger.old, Trigger.new);
}
