/**
 * @description Validation service for submission operations.
 * Contains validation logic extracted from RI_SubmitToUnderwriterHelper.
 */
public with sharing class RI_SubmissionValidator {
    /**
     * @description Validates parameters for submit required information.
     * @param policyId The policy ID.
     * @param submissionId The submission ID.
     * @param response The response text.
     */
    public static void validateSubmitParameters(Id policyId, Id submissionId, String response) {
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy ID is required.');
        }
        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }
        if (String.isBlank(response)) {
            throw new RI_SubmitToUnderwriterException('Response is required.');
        }
    }

    /**
     * @description Validates parameters for update required information response.
     * @param submissionId The submission ID.
     * @param response The response text.
     */
    public static void validateUpdateParameters(Id submissionId, String response) {
        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }
        if (String.isBlank(response)) {
            throw new RI_SubmitToUnderwriterException('Response is required.');
        }
    }

    /**
     * @description Validates submission ID for risk locations.
     * @param submissionId The submission ID.
     */
    public static void validateRiskLocationParameters(Id submissionId) {
        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }
    }
}
