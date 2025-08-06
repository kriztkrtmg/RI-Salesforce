/**
 * @description       : Underwriting Claim Handler
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 07-11-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_UnderwritingClaimHandler {
    /**
     * @description       : Claim Submission
     * @param submissionId : Id of the submission to claim
     * @return            : String
     * @throws            : AuraHandledException
     */
    @AuraEnabled
    public static String claimSubmission(Id submissionId) {
        try {
            // Get current user
            Id userId = UserInfo.getUserId();
            if(
                !Schema.sObjectType.Underwriting_Submission__c.isAccessible()
                || !Schema.sObjectType.VRNA__Policy__c.isAccessible()
                || !Schema.sObjectType.Underwriting_Submission__c.isUpdateable()
                || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()
            ) {
                Logger.error('Insufficient access to Underwriting Submission or Policy');
                Logger.saveLog();
                return 'Error: Insufficient access to Underwriting Submission or Policy';
            }

            // Query submission
            Underwriting_Submission__c submission = [
                SELECT Id, OwnerId, Policy__c, Claimed__c, Status__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];

            // Check if already claimed
            if (submission.Claimed__c == true) {
                return 'Submission is already claimed';
            }

            // Update submission fields
            submission.Claimed__c = true;
            submission.OwnerId = userId;
            submission.Status__c = 'Accepted';

            // Update policy if it exists
            if (submission.Policy__c != null) {
                VRNA__Policy__c policy = [
                    SELECT Id, VRNA__Sub_Producer_2__c
                    FROM VRNA__Policy__c
                    WHERE Id = :submission.Policy__c
                    LIMIT 1
                ];
                policy.VRNA__Sub_Producer_2__c = userId;
                update policy;
            }

            // Update submission
            update submission;

            return 'Submission claimed successfully!';

        } catch (Exception e) {
            return 'Error: ' + e.getMessage();
        }
    }
}