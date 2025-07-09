/**
 * @description       : After update trigger for Underwriting Submission
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 07-08-2025
 * @last modified by  : Arijeet
**/
trigger RI_UnderwritingSubmissionTrigger on Underwriting_Submission__c (after update) {
    RI_UnderwritingSubmissionTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
}