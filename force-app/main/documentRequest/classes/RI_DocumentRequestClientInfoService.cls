/**
 * @description Service class for handling client representative information for document requests.
 * Extracted from RI_Document_Request to reduce complexity and improve maintainability.
 * @author Sumee
 * @date 2025-09-04
 */
public with sharing class RI_DocumentRequestClientInfoService {
    /**
     * @description Get client representative information for underwriting submission document requests
     * @param docRequest The document request record
     * @return Map<String, String> Client representative information or null if not applicable
     */
    public static Map<String, String> getClientRepresentativeInfo(Document_Request__c docRequest) {
        if (!isUnderwritingSubmissionRequest(docRequest)) {
            return null;
        }

        try {
            Underwriting_Submission__c submission = getUnderwritingSubmission(docRequest.Underwriting_Submission__c);
            if (submission == null) {
                return null;
            }

            return buildClientInfoFromSubmission(submission);
        } catch (Exception e) {
            Logger.info('Error getting client representative info: ' + e.getMessage());
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Check if document request is from underwriting submission
     * @param docRequest The document request record
     * @return Boolean True if from underwriting submission, false otherwise
     */
    private static Boolean isUnderwritingSubmissionRequest(Document_Request__c docRequest) {
        return docRequest.Created_From_Underwriting_Submission__c == true &&
            docRequest.Underwriting_Submission__c != null;
    }

    /**
     * @description Get underwriting submission record
     * @param submissionId The underwriting submission ID
     * @return Underwriting_Submission__c The submission record or null if not found
     */
    private static Underwriting_Submission__c getUnderwritingSubmission(Id submissionId) {
        // Validate CRUD permissions
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            Logger.info('Insufficient permissions to access Underwriting_Submission__c records');
            Logger.saveLog();
            return null;
        }

        List<Underwriting_Submission__c> submissions = [
            SELECT
                Id,
                Email__c,
                Phone__c,
                Submitted_By__c,
                Submitted_By__r.Email,
                Submitted_By__r.Name,
                Submitted_By__r.ContactId
            FROM Underwriting_Submission__c
            WHERE Id = :submissionId
            LIMIT 1
        ];

        return submissions.isEmpty() ? null : submissions[0];
    }

    /**
     * @description Build client information from underwriting submission
     * @param submission The underwriting submission record
     * @return Map<String, String> Client representative information
     */
    private static Map<String, String> buildClientInfoFromSubmission(Underwriting_Submission__c submission) {
        Map<String, String> clientInfo = new Map<String, String>();

        if (hasSubmittedUserInfo(submission)) {
            buildInfoFromSubmittedUser(submission, clientInfo);
        } else if (hasDirectEmail(submission)) {
            buildInfoFromDirectEmail(submission, clientInfo);
        }

        return clientInfo.isEmpty() ? null : clientInfo;
    }

    /**
     * @description Check if submission has submitted user information
     * @param submission The underwriting submission record
     * @return Boolean True if has submitted user info, false otherwise
     */
    private static Boolean hasSubmittedUserInfo(Underwriting_Submission__c submission) {
        return submission.Submitted_By__c != null && String.isNotBlank(submission.Submitted_By__r.Email);
    }

    /**
     * @description Check if submission has direct email
     * @param submission The underwriting submission record
     * @return Boolean True if has direct email, false otherwise
     */
    private static Boolean hasDirectEmail(Underwriting_Submission__c submission) {
        return String.isNotBlank(submission.Email__c);
    }

    /**
     * @description Build client info from submitted user
     * @param submission The underwriting submission record
     * @param clientInfo The client info map to populate
     */
    private static void buildInfoFromSubmittedUser(
        Underwriting_Submission__c submission,
        Map<String, String> clientInfo
    ) {
        clientInfo.put('email', submission.Submitted_By__r.Email);
        clientInfo.put('phoneNumber', submission.Phone__c);

        parseAndSetName(submission.Submitted_By__r.Name, clientInfo);
    }

    /**
     * @description Build client info from direct email
     * @param submission The underwriting submission record
     * @param clientInfo The client info map to populate
     */
    private static void buildInfoFromDirectEmail(
        Underwriting_Submission__c submission,
        Map<String, String> clientInfo
    ) {
        clientInfo.put('email', submission.Email__c);
        clientInfo.put('firstName', 'Client');
        clientInfo.put('lastName', 'Representative');
        clientInfo.put('phoneNumber', submission.Phone__c);
    }

    /**
     * @description Parse full name and set first/last name in client info
     * @param fullName The full name to parse
     * @param clientInfo The client info map to populate
     */
    private static void parseAndSetName(String fullName, Map<String, String> clientInfo) {
        if (String.isNotBlank(fullName)) {
            List<String> nameParts = fullName.split(' ');
            clientInfo.put('firstName', nameParts[0]);
            clientInfo.put('lastName', nameParts.size() > 1 ? fullName.substring(fullName.indexOf(' ') + 1) : '');
        } else {
            clientInfo.put('firstName', 'Client');
            clientInfo.put('lastName', 'Representative');
        }
    }
}
