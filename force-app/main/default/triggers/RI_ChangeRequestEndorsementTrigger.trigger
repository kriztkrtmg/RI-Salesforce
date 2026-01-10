/**
 * @description       : Trigger to handle VRNA__Change_Request_Endorsement__c object.
 * @author            : Auto-generated
 * @group             : Trigger Framework
 * @last modified on  : 01-08-2026
 * @last modified by  : Ranjan Koirala
 *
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
    TF_TriggerHandlerFactory.execute(new TF_ChangeRequestTriggerHandler());
}
