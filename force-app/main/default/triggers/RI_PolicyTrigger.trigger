/**
 * AFTER:
 * 		INSERT:
 * 			a. [sharePolicyWithAgencyMembers] - Method to share the Policy record with Agency members that belong to same Agency
 *          b. [sharePolicyRecordWithAccountOwner] - Method to share the Policy record with Account owner if the Policy owner is different that Account Owner
 * BEFORE:
 *      UPDATE:
 *          a. [updatePolicyStatus] - Method to update Status of Policy based on Effective Date and Cancellation Date
 *
 */
trigger RI_PolicyTrigger on VRNA__Policy__c(after insert, before insert, before update) {
	new RI_Policy(Trigger.New, Trigger.oldMap).execute();
}
