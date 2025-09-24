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
        if (policyId == null || submissionId == null || String.isBlank(response)) {
            String errorMessage = 'Required parameters missing: ';
            List<String> missingParams = new List<String>();

            if (policyId == null) {
                missingParams.add('Policy ID');
            }
            if (submissionId == null) {
                missingParams.add('Submission ID');
            }
            if (String.isBlank(response)) {
                missingParams.add('Response');
            }

            errorMessage += String.join(missingParams, ', ');
            throw new RI_SubmitToUnderwriterException(errorMessage);
        }
    }

    /**
     * @description Validates parameters for update required information response.
     * @param submissionId The submission ID.
     * @param response The response text.
     */
    public static void validateUpdateParameters(Id submissionId, String response) {
        if (submissionId == null || String.isBlank(response)) {
            String errorMessage = 'Required parameters missing: ';
            List<String> missingParams = new List<String>();

            if (submissionId == null) {
                missingParams.add('Submission ID');
            }
            if (String.isBlank(response)) {
                missingParams.add('Response');
            }

            errorMessage += String.join(missingParams, ', ');
            throw new RI_SubmitToUnderwriterException(errorMessage);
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
