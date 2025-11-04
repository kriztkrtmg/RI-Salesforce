/**
 * @description Service for updating submission records and related data.
 * Contains update operations extracted from RI_SubmitToUnderwriterHelper.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_SubmissionUpdater {
    /**
     * @description Updates the policy status to 'Submission to Underwriters'.
     * @param policyId The policy ID.
     */
    public static void updatePolicyStatus(Id policyId) {
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Status__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        policy.VRNA__Status__c = 'Submission to Underwriters';
        update policy;
    }

    /**
     * @description Updates the submission with the response.
     * @param submissionId The submission ID.
     * @param response The response text.
     */
    public static void updateSubmissionWithResponse(Id submissionId, String response) {
        Underwriting_Submission__c submission = [
            SELECT Id, Status__c, Required_Information__c
            FROM Underwriting_Submission__c
            WHERE Id = :submissionId
            LIMIT 1
        ];

        submission.Status__c = 'Reviewing';
        appendResponseToSubmission(submission, response);
        update submission;
    }

    /**
     * @description Appends response to submission's required information.
     * @param submission The submission record.
     * @param response The response text.
     */
    private static void appendResponseToSubmission(Underwriting_Submission__c submission, String response) {
        if (String.isNotBlank(submission.Required_Information__c)) {
            submission.Required_Information__c += '\n\n--- Response ---\n' + response;
        } else {
            submission.Required_Information__c = response;
        }
    }

    /**
     * @description Gets submission record for update.
     * @param submissionId The submission ID.
     * @return The submission record.
     */
    public static Underwriting_Submission__c getSubmissionForUpdate(Id submissionId) {
        return [
            SELECT Id, Name, Status__c, Required_Information__c, OwnerId, Policy__c
            FROM Underwriting_Submission__c
            WHERE Id = :submissionId
            LIMIT 1
        ];
    }

    /**
     * @description Updates submission status to Reviewing.
     * @param submission The submission record.
     */
    public static void updateSubmissionStatus(Underwriting_Submission__c submission) {
        submission.Status__c = 'Reviewing';
        update submission;
    }

    /**
     * @description Creates a response note for the submission.
     * @param submission The submission record.
     * @param response The response text.
     */
    public static void createResponseNote(Underwriting_Submission__c submission, String response) {
        RI_Notes__c responseNote = new RI_Notes__c();
        responseNote.Name = 'Required Information Response - ' + submission.Name;
        responseNote.Content__c = response;
        responseNote.Underwriting_Submission__c = submission.Id;
        responseNote.Policy__c = submission.Policy__c;
        responseNote.OwnerId = submission.OwnerId;
        responseNote.Priority__c = 'High';
        responseNote.Share_with_Agent__c = true; // Agent responses should be visible to agents
        insert responseNote;
    }

    /**
     * @description Creates a task when agent submits response to required information
     * @param submission The submission record
     * @param agentResponse The response text from the agent
     */
    public static void createAgentResponseTask(Underwriting_Submission__c submission, String agentResponse) {
        RI_UnderwritingSubmissionService.createAgentResponseTask(submission, agentResponse);
    }
}
