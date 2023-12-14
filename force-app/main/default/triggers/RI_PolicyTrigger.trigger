/**
 * AFTER:
 * 		INSERT:
 * 			a. [sharePolicyWithAgencyMembers] - Method to share the Policy record with Agency members that belong to same Agency
 * 
 */
trigger RI_PolicyTrigger on VRNA__Policy__c (after insert) {
    new RI_Policy(Trigger.New, Trigger.oldMap).execute();
}