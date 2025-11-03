/**
 * @description Helper class for RI_SubmitToUnderwriterController to reduce complexity.
 * Contains complex business logic methods that were extracted from the main controller.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_SubmitToUnderwriterHelper {
    /**
     * @description Submits required information for a policy submission.
     * @param policyId The policy ID.
     * @param submissionId The submission ID.
     * @param response The response text.
     * @throws RI_SubmitToUnderwriterException if parameters are invalid or operation fails.
     */
    public static void submitRequiredInformation(Id policyId, Id submissionId, String response) {
        RI_SubmissionValidator.validateSubmitParameters(policyId, submissionId, response);

        try {
            RI_SubmissionUpdater.updatePolicyStatus(policyId);
            RI_SubmissionUpdater.updateSubmissionWithResponse(submissionId, response);
        } catch (QueryException e) {
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (DmlException e) {
            throw new RI_SubmitToUnderwriterException('Failed to update records: ' + e.getMessage());
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while submitting required information: ' + e.getMessage()
            );
        }
    }

    /**
     * @description Updates the required information response for a submission.
     * @param submissionId The submission ID.
     * @param response The response text.
     * @throws RI_SubmitToUnderwriterException if parameters are invalid or operation fails.
     */
    public static void updateRequiredInformationResponse(Id submissionId, String response) {
        RI_SubmissionValidator.validateUpdateParameters(submissionId, response);

        try {
            Underwriting_Submission__c submission = RI_SubmissionUpdater.getSubmissionForUpdate(submissionId);
            RI_SubmissionUpdater.updateSubmissionStatus(submission);
            RI_SubmissionUpdater.createResponseNote(submission, response);
            RI_SubmissionUpdater.createAgentResponseTask(submission, response);
            RI_SubmissionNotificationService.sendNotificationToOwner(
                submission.Name,
                submission.OwnerId,
                submission.Id
            );
        } catch (QueryException e) {
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (DmlException e) {
            throw new RI_SubmitToUnderwriterException('Failed to update submission record: ' + e.getMessage());
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while updating required information response: ' + e.getMessage()
            );
        }
    }

    /**
     * @description Gets risk locations for a submission.
     * @param submissionId The submission ID.
     * @return List of risk location maps.
     * @throws RI_SubmitToUnderwriterException if submission ID is invalid or operation fails.
     */
    public static List<Map<String, Object>> getRiskLocations(Id submissionId) {
        RI_SubmissionValidator.validateRiskLocationParameters(submissionId);

        try {
            Underwriting_Submission__c submission = RI_RiskLocationService.getSubmissionForRiskLocations(submissionId);
            if (submission.Policy__c == null) {
                return new List<Map<String, Object>>();
            }

            Id premisesRecordTypeId = RI_RiskLocationService.getPremisesRecordTypeId();
            List<VRNA__Schedule__c> schedules = RI_RiskLocationService.getSchedulesForPolicy(
                submission.Policy__c,
                premisesRecordTypeId
            );
            return RI_RiskLocationService.convertSchedulesToRiskLocations(schedules);
        } catch (QueryException e) {
            Logger.debug('QueryException caught: ' + e.getMessage());
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (Exception e) {
            Logger.debug('Exception caught: ' + e.getMessage());
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while retrieving risk locations: ' + e.getMessage()
            );
        }
    }

    /**
     * @description Gets risk locations for a policy (for modal display)
     * @param policyId The policy ID
     * @return List of risk location data
     */
    public static List<Map<String, Object>> getRiskLocationsByPolicy(Id policyId) {
        if (policyId == null) {
            return new List<Map<String, Object>>();
        }

        try {
            Id premisesRecordTypeId = RI_RiskLocationService.getPremisesRecordTypeId();
            List<VRNA__Schedule__c> schedules = RI_RiskLocationService.getSchedulesForPolicy(
                policyId,
                premisesRecordTypeId
            );
            return RI_RiskLocationService.convertSchedulesToRiskLocations(schedules);
        } catch (Exception e) {
            Logger.debug('Exception caught while getting risk locations by policy: ' + e.getMessage());
            // Return empty list instead of throwing exception for better UX
            return new List<Map<String, Object>>();
        }
    }
}
