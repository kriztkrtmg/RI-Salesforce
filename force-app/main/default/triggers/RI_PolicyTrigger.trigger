/**
 * AFTER:
 * 		INSERT:
 * 			a. [sharePolicyWithAgencyMembers] - Method to share the Policy record with Agency members that belong to same Agency
 *          b. [sharePolicyRecordWithAccountOwner] - Method to share the Policy record with Account owner if the Policy owner is different that Account Owner
 * 
 */
trigger RI_PolicyTrigger on VRNA__Policy__c (after insert, after update) {
    new RI_Policy(Trigger.New, Trigger.oldMap).execute();
}