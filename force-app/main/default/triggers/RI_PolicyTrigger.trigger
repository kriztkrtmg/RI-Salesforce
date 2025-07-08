/**
 * AFTER:
 * 		INSERT:
 * 			a. [sharePolicyWithAgencyMembers] - Method to share Policy records with Agency Members
 *          b. [sharePolicyRecordWithAccountOwner] - Method to share the Policy record with Account Owner if the Policy Owner is different that Account Owner
 * 		UPDATE:
 * 			a. [sharePolicyWithAgencyMembers] - Method to share Policy records with Agency Members (for owner updated Policy records)
 * 		DELETE:
 * 			a. [updatePremiumCategoryAfterDelete] - Method to update Premium Category for affected accounts
 * BEFORE:
 *      UPDATE:
 *          a. [updatePolicyStatus] - Method to update Status of Policy based on Effective Date and Cancellation Date
 *
 */

trigger RI_PolicyTrigger on VRNA__Policy__c(before insert, after insert, before update, after update, after delete) {
    RI_Policy.execute(Trigger.old, Trigger.new);
}
