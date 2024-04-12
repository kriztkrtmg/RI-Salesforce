/**
 * AFTER:
 * 		INSERT:
 * 			a. [sharePolicyWithAgencyMembers] - Method to share the Policy record with Agency members that belong to same Agency
 *          b. [sharePolicyRecordWithAccountOwner] - Method to share the Policy record with Account owner if the Policy owner is different that Account Owner
 //delete comment from here later
 *          c. [processDownloadedRenewal] - Method to update the policy status to Payment Pending when Renewal is coming from carrier downloads
 *     UPDATE:
 *          a. [processDownloadedRenewal] - Method to update the policy status to Payment Pending when Renewal is coming from carrier downloads
 //delete comment up to here
 * BEFORE:
 * 		INSERT:
 *          a. [processDownloadedRenewal] - Method to update the policy status to Payment Pending when Renewal is coming from carrier downloads
 *     UPDATE:
 *          a. [processDownloadedRenewal] - Method to update the policy status to Payment Pending when Renewal is coming from carrier downloads
 */
trigger RI_PolicyTrigger on VRNA__Policy__c (before insert,after insert,before update) {
    new RI_Policy(Trigger.New, Trigger.oldMap).execute();
}