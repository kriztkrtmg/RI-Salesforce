/**
 * @description       : Trigger for Underwriting Submission (Before and After Update)
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 07-09-2025
 * @last modified by  : Arijeet
**/
trigger RI_UnderwritingSubmissionTrigger on Underwriting_Submission__c (before update, after update) {
    RI_UnderwritingSubmissionTriggerHandler.handleTrigger(Trigger.new, Trigger.oldMap, Trigger.isBefore, Trigger.isAfter, Trigger.isUpdate);
}