/**
 * AFTER:
 * 		INSERT:
 * 			a. [updatePolicyLatestCancellationReason] - Method to update Latest Cancellation Reason on related Policy
 * 		UPDATE:
 * 			a. [updatePolicyLatestCancellationReason] - Method to update Latest Cancellation Reason on related Policy
 * 		DELETE:
 * 			a. [updatePolicyLatestCancellationReason] - Method to update Latest Cancellation Reason on related Policy (remove if no other cancellation records)
 */

trigger RI_ChangeRequestEndorsementTrigger on VRNA__Change_Request_Endorsement__c(
    after insert,
    after update,
    after delete
) {
    RI_ChangeRequestEndorsement.execute(Trigger.old, Trigger.new);
}
