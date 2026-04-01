/**
 * @description       : Trigger to handle VRNA__Change_Request_Endorsement__c object.
 * @author            : Auto-generated
 * @group             : Trigger Framework
 * @last modified on  : 02-18-2026
 * @last modified by  : Ranjan Koirala
 *
 * AFTER:
 * 		INSERT:
 * 			a. [updatePolicyFields] - Updates Latest_Cancellation_Reason__c, Latest_PCH_Type__c, Ever_Cancelled__c, and Cancellation_Notice_Received_Date__c on related Policy
 * 		UPDATE:
 * 			a. [updatePolicyFields] - Updates Latest_Cancellation_Reason__c, Latest_PCH_Type__c, Ever_Cancelled__c, and Cancellation_Notice_Received_Date__c on related Policy
 * 		DELETE:
 * 			a. [updatePolicyFields] - Updates Latest_Cancellation_Reason__c, Latest_PCH_Type__c, Ever_Cancelled__c, and Cancellation_Notice_Received_Date__c on related Policy
 */

trigger RI_ChangeRequestEndorsementTrigger on VRNA__Change_Request_Endorsement__c(
    after insert,
    after update,
    after delete
) {
    TF_TriggerHandlerFactory.execute(new TF_ChangeRequestTriggerHandler());
}
